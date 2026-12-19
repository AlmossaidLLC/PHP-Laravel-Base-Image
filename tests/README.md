# Image Tests

`test-images.sh` smoke-tests the `php-laravel-base` images. It pulls each image, runs it on the
requested platform, and checks that it is patched and works. Results are printed to the terminal
and written to a log file.

## Requirements

- Docker running locally
- To test `linux/amd64` on Apple Silicon (or `linux/arm64` on Intel), Docker must support
  emulation. Docker Desktop and OrbStack do this out of the box.
- Run it with `bash`, as in the examples below. It works with macOS's built-in bash 3.2.

## Quick Start

From the repository root:

```bash
# Test every published tag (8.2, 8.3, 8.4, 8.5, 8.6, latest) on amd64 and arm64
bash tests/test-images.sh
```

This writes the log to `storage/image-tests-<YYYY-MM-DD-HHMM>.log`. The `storage/` folder is
git-ignored, so logs are never committed.

## What Is Checked

For each image and platform:

| Check | Passes when |
|-------|-------------|
| PHP version | PHP is at or above the minimum patched version |
| Extensions | All 15 extensions load (`pdo_mysql`, `pdo_pgsql`, `mysqli`, `mbstring`, `pcntl`, `bcmath`, `zip`, `intl`, `gd`, `exif`, `soap`, `xsl`, `sockets`, `redis`, `imagick`) |
| OPcache | `opcache.enable` and `opcache.enable_cli` are on |
| Startup warnings | `php -v` prints no warnings or errors |
| php-fpm config | `php-fpm -t` succeeds |
| php-fpm runtime | The container starts and php-fpm is ready to handle connections |
| Tools | Composer, Laravel Installer, Envoy, PHPUnit, PHP_CodeSniffer and PHP-CS-Fixer are installed |
| Non-root user | `appuser` exists with uid 1000 |

The log also records each image's digest, creation date, size, architecture, and the versions
of Pest, Node.js and npm.

The minimum patched versions are read from `PHP_VERSIONS` in [`php-versions.sh`](../php-versions.sh). After a PHP security
release, bump the versions there, rebuild with `./build.sh all`, then run this test. Any image
still on an older PHP version fails with `PHP x.y.z is VULNERABLE`.

## Usage

```bash
bash tests/test-images.sh [logfile] ["<image>|<platform>|<min_php_version>" ...]
```

| Argument | Default | Description |
|----------|---------|-------------|
| `logfile` | `storage/image-tests-<date>.log` | Where to write the log. Existing files are appended to. |
| `"<image>\|<platform>\|<min_php_version>"` | every configured minor tag on both platforms, plus `latest` | One image to test. Repeat for more. |

| Environment variable | Default | Description |
|----------------------|---------|-------------|
| `REPO` | `almossaidllc/php-laravel-base` | Docker Hub repository used for the default tag list |
| `PLATFORMS` | `linux/amd64 linux/arm64` | Platforms used for the default tag list |

### Examples

```bash
# Everything, custom log file
bash tests/test-images.sh storage/before-release.log

# Only arm64 (faster on Apple Silicon, no emulation)
PLATFORMS=linux/arm64 bash tests/test-images.sh

# A single tag on one platform
bash tests/test-images.sh storage/8.4.log "almossaidllc/php-laravel-base:8.4|linux/amd64|8.4.29"

# A local build before pushing (built with: ./build.sh local 8.5)
bash tests/test-images.sh storage/local.log "php-laravel-base:8.5|linux/arm64|8.5.14"
```

Images with a `/` in the name (Docker Hub images) are pulled first. Local images such as
`php-laravel-base:8.5` are used as-is and are only available for your machine's architecture.

> **zsh tip:** when building image names from a variable, write `"${R}:latest"`, not
> `"$R:latest"`. In zsh, `$R:l` is a modifier that lowercases `$R`, which drops the `l`
> and produces an invalid tag like `php-laravel-baseatest`.

## Reading the Results

Each image gets a block of `[PASS]` / `[FAIL]` lines, and a summary is printed at the end:

```
==================================================================
 SUMMARY: 12 passed, 0 failed
==================================================================
  PASS  almossaidllc/php-laravel-base:8.2 (linux/amd64) - PHP 8.2.37
  PASS  almossaidllc/php-laravel-base:8.2 (linux/arm64) - PHP 8.2.37
  ...
```

The script exits with code `0` when every image passes and `1` when any check fails, so it can
be used in CI.

## Runtime

Expect roughly 15 to 30 seconds per image and platform after the image is pulled. Emulated
platforms (amd64 on Apple Silicon) are slower. A full run of 12 image/platform combinations takes about 3 to 6 minutes.
