#!/bin/bash
# Smoke-tests php-laravel-base images. See tests/README.md.
# Usage: tests/test-images.sh [logfile] ["<image>|<platform>|<min_php_version>" ...]

ROOT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)"
REPO="${REPO:-almossaidllc/php-laravel-base}"
PLATFORMS="${PLATFORMS:-linux/amd64 linux/arm64}"
EXPECTED_EXT="pdo_mysql pdo_pgsql mysqli mbstring pcntl bcmath zip intl gd exif soap xsl sockets redis imagick"

if [[ "${1:-}" == "-h" || "${1:-}" == "--help" ]]; then
    sed -n '2,3p' "$0" | sed 's/^# //'
    exit 0
fi

# Read the same pinned releases as the build script and CI.
source "${ROOT_DIR}/php-versions.sh" || exit 1

LOG="${1:-${ROOT_DIR}/storage/image-tests-$(date -u +%Y-%m-%d-%H%M).log}"
if [[ $# -gt 0 ]]; then shift; fi
mkdir -p "$(dirname "$LOG")"

SPECS=("$@")
if [ ${#SPECS[@]} -eq 0 ]; then
    for v in "${PHP_VERSIONS[@]}"; do
        for p in $PLATFORMS; do SPECS+=("${REPO}:${v%.*}|${p}|${v}"); done
    done
    latest="${PHP_VERSIONS[${#PHP_VERSIONS[@]}-1]}"
    for p in $PLATFORMS; do SPECS+=("${REPO}:latest|${p}|${latest}"); done
fi

log() { echo "$@" | tee -a "$LOG"; }

version_ge() { [ "$(printf '%s\n%s\n' "$2" "$1" | sort -V | head -1)" = "$2" ]; }

PASS_TOTAL=0; FAIL_TOTAL=0
SUMMARY=()

log "=================================================================="
log " php-laravel-base image test run - $(date -u '+%Y-%m-%d %H:%M:%S UTC')"
log " Minimum patched PHP versions: ${PHP_VERSIONS[*]}"
log "=================================================================="

for spec in "${SPECS[@]}"; do
    IFS='|' read -r IMAGE PLATFORM MIN <<< "$spec"
    fails=0
    log ""
    log "------------------------------------------------------------------"
    log "IMAGE: ${IMAGE}   PLATFORM: ${PLATFORM}"
    log "------------------------------------------------------------------"

    if [[ "$IMAGE" == */* ]]; then
        if ! docker pull -q --platform "$PLATFORM" "$IMAGE" >/dev/null 2>>"$LOG"; then
            log "[FAIL] pull failed"
            SUMMARY+=("FAIL  ${IMAGE} (${PLATFORM}) - pull failed"); FAIL_TOTAL=$((FAIL_TOTAL+1)); continue
        fi
    fi
    log "digest:   $(docker image inspect "$IMAGE" --format '{{index .RepoDigests 0}}' 2>/dev/null || echo local-only)"
    log "created:  $(docker image inspect "$IMAGE" --format '{{.Created}}')"
    log "size:     $(docker image inspect "$IMAGE" --format '{{.Size}}' | awk '{printf "%.0f MB", $1/1000/1000}')"

    run() { docker run --rm --platform "$PLATFORM" "$IMAGE" sh -c "$1" 2>&1; }

    arch=$(run 'uname -m'); log "arch:     ${arch}"

    ver=$(run 'php -r "echo PHP_VERSION;"')
    if version_ge "$ver" "$MIN"; then
        log "[PASS] PHP ${ver} (>= ${MIN}, patched)"
    else
        log "[FAIL] PHP ${ver} is VULNERABLE (needs >= ${MIN})"; fails=$((fails+1))
    fi

    mods=$(run 'php -m')
    missing=""
    for e in $EXPECTED_EXT; do echo "$mods" | grep -qix "$e" || missing="$missing $e"; done
    if [ -z "$missing" ]; then log "[PASS] extensions: all 15 present"; else log "[FAIL] missing extensions:${missing}"; fails=$((fails+1)); fi

    op=$(run 'php -r "echo (int) ini_get(\"opcache.enable\"), \"/\", (int) ini_get(\"opcache.enable_cli\"), \"/\", ini_get(\"opcache.jit\");"')
    if [[ "$op" == 1/1/* ]]; then log "[PASS] opcache enabled (enable/cli/jit = ${op})"; else log "[FAIL] opcache not enabled (${op})"; fails=$((fails+1)); fi

    warn=$(run 'php -v >/dev/null' | grep -iE "warning|error" || true)
    if [ -z "$warn" ]; then log "[PASS] no PHP startup warnings"; else log "[FAIL] startup warnings: ${warn}"; fails=$((fails+1)); fi

    if run 'php-fpm -t' | grep -q "test is successful"; then log "[PASS] php-fpm config test"; else log "[FAIL] php-fpm config test"; fails=$((fails+1)); fi

    cid=$(docker run -d --platform "$PLATFORM" "$IMAGE")
    sleep 4
    if [ "$(docker inspect -f '{{.State.Running}}' "$cid")" = "true" ] && docker logs "$cid" 2>&1 | grep -q "ready to handle connections"; then
        log "[PASS] php-fpm starts and is ready to handle connections"
    else
        log "[FAIL] php-fpm did not start"; docker logs "$cid" >>"$LOG" 2>&1; fails=$((fails+1))
    fi
    docker rm -f "$cid" >/dev/null

    tools=$(run 'composer --version 2>/dev/null | head -1; laravel --version; envoy --version; phpunit --version | head -1; phpcs --version; php-cs-fixer --version 2>/dev/null | head -1; echo "Pest $(composer global show pestphp/pest 2>/dev/null | sed -n "s/^versions : \* //p")"; node --version; npm --version')
    log "tools:"; echo "$tools" | sed 's/^/          /' | tee -a "$LOG"
    for t in Composer "Laravel Installer" "Envoy" PHPUnit "PHP_CodeSniffer" "PHP CS Fixer"; do
        echo "$tools" | grep -qi "$t" || { log "[FAIL] tool missing: $t"; fails=$((fails+1)); }
    done

    user=$(run 'id appuser')
    if [[ "$user" == *"uid=1000(appuser)"* ]]; then log "[PASS] non-root user: ${user}"; else log "[FAIL] appuser missing"; fails=$((fails+1)); fi

    if [ "$fails" -eq 0 ]; then
        SUMMARY+=("PASS  ${IMAGE} (${PLATFORM}) - PHP ${ver}"); PASS_TOTAL=$((PASS_TOTAL+1))
    else
        SUMMARY+=("FAIL  ${IMAGE} (${PLATFORM}) - PHP ${ver} - ${fails} check(s) failed"); FAIL_TOTAL=$((FAIL_TOTAL+1))
    fi
done

log ""
log "=================================================================="
log " SUMMARY: ${PASS_TOTAL} passed, ${FAIL_TOTAL} failed"
log "=================================================================="
for s in "${SUMMARY[@]}"; do log "  $s"; done
log ""
log "Log file: ${LOG}"

[ "$FAIL_TOTAL" -eq 0 ]
