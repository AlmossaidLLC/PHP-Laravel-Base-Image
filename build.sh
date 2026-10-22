#!/bin/bash

# ==========================================
# Multi-Platform Docker Build Script
# ==========================================

set -e

# Load environment variables from .env file
SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
if [[ -f "${SCRIPT_DIR}/.env" ]]; then
    echo "Loading credentials from .env file..."
    export $(grep -v '^#' "${SCRIPT_DIR}/.env" | xargs)
fi

# Configuration - Can be set via .env file or environment variables
DOCKER_USERNAME="${DOCKER_USERNAME:-your-dockerhub-username}"
DOCKER_TOKEN="${DOCKER_TOKEN:-}"
IMAGE_NAME="${IMAGE_NAME:-php-laravel-base}"
PLATFORMS="linux/amd64,linux/arm64"

# PHP versions to build, pinned to exact patch releases so a stale cached base
# image can never be reused. Bump these whenever php.net ships a security release.
# Current: fixes CVE-2026-109618 and CVE-2026-109619 (released 2026-10-21).
PHP_VERSIONS=("8.2.35" "8.3.36" "8.4.27" "8.5.12")

# Colors for output
RED='\033[0;31m'
GREEN='\033[0;32m'
YELLOW='\033[1;33m'
NC='\033[0m' # No Color

echo -e "${GREEN}===========================================${NC}"
echo -e "${GREEN}  PHP Laravel Base Image Builder${NC}"
echo -e "${GREEN}===========================================${NC}"

# Resolve "8.4" or "8.4.27" to the pinned patch release from PHP_VERSIONS
resolve_php_version() {
    local requested=$1
    local v
    for v in "${PHP_VERSIONS[@]}"; do
        if [[ "$v" == "$requested" || "${v%.*}" == "$requested" ]]; then
            echo "$v"
            return 0
        fi
    done
    echo -e "${RED}Error: unsupported PHP version '${requested}'. Supported: ${PHP_VERSIONS[*]}${NC}" >&2
    return 1
}

latest_php_version() {
    echo "${PHP_VERSIONS[${#PHP_VERSIONS[@]}-1]}"
}

# Check if logged in to Docker Hub
check_docker_login() {
    echo -e "\n${YELLOW}Checking Docker Hub authentication...${NC}"
    
    # If token is provided, login automatically
    if [[ -n "${DOCKER_TOKEN}" && -n "${DOCKER_USERNAME}" ]]; then
        echo -e "Logging in with credentials from .env..."
        echo "${DOCKER_TOKEN}" | docker login -u "${DOCKER_USERNAME}" --password-stdin
        echo -e "${GREEN}✓ Logged in as ${DOCKER_USERNAME}${NC}"
        return 0
    fi
    
    # Check if already logged in
    if ! docker info 2>/dev/null | grep -q "Username"; then
        echo -e "${YELLOW}You need to login to Docker Hub first${NC}"
        echo -e "Either:"
        echo -e "  1. Add DOCKER_USERNAME and DOCKER_TOKEN to .env file"
        echo -e "  2. Run: ${GREEN}docker login${NC}"
        exit 1
    fi
    
    echo -e "${GREEN}✓ Already logged in to Docker Hub${NC}"
}

# Setup buildx builder for multi-platform builds
setup_buildx() {
    echo -e "\n${YELLOW}Setting up Docker Buildx...${NC}"
    
    # Recreate the builder if it is missing or bound to an unreachable Docker engine
    if ! docker buildx inspect multiplatform-builder --bootstrap &>/dev/null; then
        echo "Creating new buildx builder..."
        docker buildx rm multiplatform-builder &>/dev/null || true
        docker buildx create --name multiplatform-builder --driver docker-container --bootstrap
    fi
    
    docker buildx use multiplatform-builder
    echo -e "${GREEN}Buildx ready!${NC}"
}

# Build and push a specific PHP version
# Tags: <minor> (e.g. 8.4), <patch> (e.g. 8.4.27) and any extra tags passed after the version
build_version() {
    local php_version
    php_version=$(resolve_php_version "$1") || exit 1
    shift
    local minor_version="${php_version%.*}"
    local repo="${DOCKER_USERNAME}/${IMAGE_NAME}"
    local tag_args=(--tag "${repo}:${minor_version}" --tag "${repo}:${php_version}")
    local extra_tag
    for extra_tag in "$@"; do
        tag_args+=(--tag "${repo}:${extra_tag}")
    done
    
    echo -e "\n${YELLOW}Building PHP ${php_version}...${NC}"
    echo -e "Image: ${repo}:${minor_version} (also: ${php_version}${*:+ $*})"
    echo -e "Platforms: ${PLATFORMS}"
    echo -e "${YELLOW}Note: Multi-platform builds can take 20-30+ minutes. Please be patient...${NC}"
    echo -e "${YELLOW}Building for both amd64 and arm64 architectures...${NC}\n"
    
    if docker buildx build \
        --platform "${PLATFORMS}" \
        --build-arg PHP_VERSION="${php_version}" \
        --pull \
        "${tag_args[@]}" \
        --push \
        --progress=plain \
        .; then
        echo -e "\n${GREEN}✓ PHP ${php_version} built and pushed successfully!${NC}"
        echo -e "${GREEN}✓ Image now supports both linux/amd64 and linux/arm64${NC}"
    else
        echo -e "\n${RED}✗ Build failed. Check the error messages above.${NC}"
        exit 1
    fi
}

# Build latest tag (points to highest PHP version)
build_latest() {
    local latest_version
    latest_version=$(latest_php_version)
    
    echo -e "\n${YELLOW}Building 'latest' tag (PHP ${latest_version})...${NC}"
    build_version "${latest_version}" latest
    echo -e "${GREEN}✓ Latest tag pushed successfully!${NC}"
}

# Build single version locally (for testing)
build_local() {
    local php_version
    php_version=$(resolve_php_version "${1:-8.3}") || exit 1
    local full_tag="${IMAGE_NAME}:${php_version%.*}"
    
    echo -e "\n${YELLOW}Building PHP ${php_version} locally...${NC}"
    
    docker build \
        --build-arg PHP_VERSION="${php_version}" \
        --pull \
        --tag "${full_tag}" \
        .
    
    echo -e "${GREEN}✓ Local build complete: ${full_tag}${NC}"
}

# Build and push single platform (faster, for quick deployments)
# WARNING: This only builds for the local platform (arm64 on Mac, amd64 on Linux)
build_and_push_single() {
    local php_version
    php_version=$(resolve_php_version "${1:-8.3}") || exit 1
    local full_tag="${DOCKER_USERNAME}/${IMAGE_NAME}:${php_version%.*}"
    
    echo -e "\n${YELLOW}Building and pushing PHP ${php_version} (single platform - LOCAL ARCH ONLY)...${NC}"
    echo -e "${RED}WARNING: This will only build for your local architecture!${NC}"
    echo -e "${RED}For multi-platform support (amd64+arm64), use: ${GREEN}./build.sh version ${php_version}${NC}"
    echo -e "Image: ${full_tag}"
    
    read -p "Continue with single-platform build? (y/N): " -n 1 -r
    echo
    if [[ ! $REPLY =~ ^[Yy]$ ]]; then
        echo -e "${YELLOW}Build cancelled. Use './build.sh version ${php_version}' for multi-platform build.${NC}"
        exit 1
    fi
    
    docker build \
        --build-arg PHP_VERSION="${php_version}" \
        --pull \
        --tag "${full_tag}" \
        .
    
    echo -e "\n${YELLOW}Pushing to Docker Hub...${NC}"
    docker push "${full_tag}"
    
    echo -e "${GREEN}✓ PHP ${php_version} pushed successfully!${NC}"
    echo -e "${YELLOW}Note: This image is only available for $(uname -m) architecture${NC}"
}

# Push an existing local image
# WARNING: This only pushes for the local platform architecture
push_image() {
    local php_version
    php_version=$(resolve_php_version "${1:-8.3}") || exit 1
    php_version="${php_version%.*}"
    local local_tag="${IMAGE_NAME}:${php_version}"
    local remote_tag="${DOCKER_USERNAME}/${IMAGE_NAME}:${php_version}"
    
    echo -e "\n${YELLOW}Tagging and pushing ${local_tag}...${NC}"
    echo -e "${RED}WARNING: This will only push for your local architecture ($(uname -m))!${NC}"
    echo -e "${RED}For multi-platform support, rebuild using: ${GREEN}./build.sh version ${php_version}${NC}"
    
    # Tag the local image with remote name
    docker tag "${local_tag}" "${remote_tag}"
    
    # Push to Docker Hub
    echo -e "Pushing to: ${remote_tag}"
    docker push "${remote_tag}"
    
    echo -e "${GREEN}✓ Pushed ${remote_tag} successfully!${NC}"
    echo -e "${YELLOW}Note: This image is only available for $(uname -m) architecture${NC}"
}

# Push all local images
push_all() {
    echo -e "\n${YELLOW}Pushing all local images to Docker Hub...${NC}"
    
    for version in "${PHP_VERSIONS[@]}"; do
        version="${version%.*}"
        local local_tag="${IMAGE_NAME}:${version}"
        if docker image inspect "${local_tag}" &>/dev/null; then
            push_image "${version}"
        else
            echo -e "${RED}✗ ${local_tag} not found locally, skipping...${NC}"
        fi
    done
    
    # Push latest if exists
    if docker image inspect "${IMAGE_NAME}:latest" &>/dev/null; then
        local remote_latest="${DOCKER_USERNAME}/${IMAGE_NAME}:latest"
        docker tag "${IMAGE_NAME}:latest" "${remote_latest}"
        docker push "${remote_latest}"
        echo -e "${GREEN}✓ Pushed latest tag${NC}"
    fi
    
    echo -e "\n${GREEN}All available images pushed!${NC}"
}

# Rebuild and push existing image for multi-platform support
rebuild_multiarch() {
    local php_version="${1:-8.3}"
    
    if [[ -z "${1:-}" ]]; then
        echo -e "${RED}Error: Please specify a PHP version${NC}"
        echo -e "Usage: $0 rebuild-multiarch <version>"
        echo -e "Example: $0 rebuild-multiarch 8.4"
        exit 1
    fi
    
    echo -e "\n${YELLOW}Rebuilding PHP ${php_version} for multi-platform support...${NC}"
    echo -e "This will rebuild and push for: ${PLATFORMS}"
    
    check_docker_login
    setup_buildx
    build_version "$php_version"
    
    echo -e "\n${GREEN}✓ Multi-platform rebuild complete!${NC}"
    echo -e "The image ${DOCKER_USERNAME}/${IMAGE_NAME}:${php_version} now supports both amd64 and arm64"
}

# Show usage
usage() {
    echo -e "\nUsage: $0 [command] [options]"
    echo -e "\nCommands:"
    echo -e "  ${GREEN}all${NC}                    Build and push all PHP versions (multi-platform: amd64+arm64)"
    echo -e "  ${GREEN}version <ver>${NC}          Build and push a specific version (multi-platform)"
    echo -e "  ${GREEN}latest${NC}                Build and push only the latest tag (multi-platform)"
    echo -e "  ${GREEN}local [ver]${NC}           Build locally for testing (default: 8.3)"
    echo -e "  ${GREEN}push [ver]${NC}            Push an existing local image to Docker Hub (single platform)"
    echo -e "  ${GREEN}push-all${NC}              Push all existing local images to Docker Hub (single platform)"
    echo -e "  ${GREEN}quick <ver>${NC}           Build and push single platform (faster, local arch only)"
    echo -e "  ${GREEN}rebuild-multiarch <ver>${NC} Rebuild existing image for multi-platform support"
    echo -e "  ${GREEN}setup${NC}                 Setup buildx builder only"
    echo -e "\nEnvironment Variables (set in .env file):"
    echo -e "  ${GREEN}DOCKER_USERNAME${NC}  Your Docker Hub username"
    echo -e "  ${GREEN}DOCKER_TOKEN${NC}     Your Docker Hub access token"
    echo -e "\nSupported PHP versions (pinned): ${PHP_VERSIONS[*]}"
    echo -e "Pass either the minor (8.4) or the exact patch release (8.4.27)."
    echo -e "\nExamples:"
    echo -e "  $0 local 8.3              # Build locally for testing"
    echo -e "  $0 version 8.4            # Build and push 8.4 (multi-platform) ${GREEN}← RECOMMENDED${NC}"
    echo -e "  $0 rebuild-multiarch 8.4  # Fix existing 8.4 image (add amd64 support)"
    echo -e "  $0 quick 8.3              # Build and push 8.3 (single platform - local arch only)"
    echo -e "  $0 all                    # Build and push all versions (multi-platform)"
}

# Main script
main() {
    case "${1:-}" in
        all)
            check_docker_login
            setup_buildx
            for version in "${PHP_VERSIONS[@]}"; do
                if [[ "$version" == "$(latest_php_version)" ]]; then
                    build_version "$version" latest
                else
                    build_version "$version"
                fi
            done
            echo -e "\n${GREEN}===========================================${NC}"
            echo -e "${GREEN}All images built and pushed successfully!${NC}"
            echo -e "${GREEN}===========================================${NC}"
            ;;
        version)
            if [[ -z "${2:-}" ]]; then
                echo -e "${RED}Error: Please specify a PHP version${NC}"
                usage
                exit 1
            fi
            check_docker_login
            setup_buildx
            build_version "$2"
            ;;
        latest)
            check_docker_login
            setup_buildx
            build_latest
            ;;
        local)
            build_local "${2:-8.3}"
            ;;
        push)
            check_docker_login
            push_image "${2:-8.3}"
            ;;
        push-all)
            check_docker_login
            push_all
            ;;
        quick)
            if [[ -z "${2:-}" ]]; then
                echo -e "${RED}Error: Please specify a PHP version${NC}"
                usage
                exit 1
            fi
            check_docker_login
            build_and_push_single "$2"
            ;;
        rebuild-multiarch)
            rebuild_multiarch "$2"
            ;;
        setup)
            setup_buildx
            ;;
        *)
            usage
            ;;
    esac
}

main "$@"
