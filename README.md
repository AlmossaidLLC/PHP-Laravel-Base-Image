<p align="center">
  <img src="./logos/logo-v2.svg" width="180" alt="PHP Laravel Base Image Logo">
</p>

<h1 align="center">PHP Laravel Base Image</h1>

<p align="center">
  <strong>A highly optimized, multi-platform Docker base image for Laravel projects.</strong><br>
  Pre-configured with all essential PHP extensions, tools, and optimizations for production-ready Laravel applications.
</p>

<p align="center">
  <img src="https://img.shields.io/badge/PHP-8.2%20|%208.3%20|%208.4%20|%208.5%20|%208.6-777BB4?style=flat-square&logo=php&logoColor=white" alt="PHP Versions">
  <img src="https://img.shields.io/badge/Laravel-Ready-FF2D20?style=flat-square&logo=laravel&logoColor=white" alt="Laravel Ready">
  <img src="https://img.shields.io/badge/Docker-Multi--Platform-2496ED?style=flat-square&logo=docker&logoColor=white" alt="Docker">
</p>

## Features

- 🚀 **Optimized for Laravel** - Pre-configured PHP settings and extensions
- 🏗️ **Multi-Platform** - Supports `linux/amd64` and `linux/arm64`
- 📦 **Multiple PHP Versions** - 8.2, 8.3, 8.4, 8.5, and 8.6
- ⚡ **OPcache + JIT** - Enabled for maximum performance
- 🛠️ **Global Tools** - Composer, Laravel Installer, PHPUnit, Pest, and more
- 🔒 **Security** - Non-root user available, minimal attack surface

## Installation

After the release workflow succeeds, pull the corresponding image from Docker Hub.

```bash
# Pull latest (PHP 8.6)
docker pull almossaidllc/php-laravel-base:latest

# Or specific PHP version
docker pull almossaidllc/php-laravel-base:8.6
docker pull almossaidllc/php-laravel-base:8.5
docker pull almossaidllc/php-laravel-base:8.4
docker pull almossaidllc/php-laravel-base:8.3
docker pull almossaidllc/php-laravel-base:8.2

# Or pin an exact patch release
docker pull almossaidllc/php-laravel-base:8.4.29
```

## Quick Start

### Use in Your Project

```dockerfile
FROM almossaidllc/php-laravel-base:8.3

WORKDIR /var/www/html

# Copy application
COPY . .

# Install dependencies
RUN composer install --no-dev --optimize-autoloader

# Set permissions
RUN chown -R appuser:appgroup storage bootstrap/cache

USER appuser

CMD ["php-fpm"]
```

### Create New Laravel Project

```bash
docker run --rm -v $(pwd):/app -w /app almossaidllc/php-laravel-base:8.3 \
    laravel new my-project
```

## Included PHP Extensions

| Extension | Purpose |
|-----------|---------|
| `pdo_mysql` | MySQL database |
| `pdo_pgsql` | PostgreSQL database |
| `mysqli` | MySQL improved |
| `redis` | Redis cache/queue |
| `gd` | Image processing |
| `imagick` | ImageMagick support |
| `exif` | Image metadata |
| `intl` | Internationalization |
| `mbstring` | Multibyte strings |
| `bcmath` | Arbitrary precision math |
| `opcache` | Bytecode caching |
| `pcntl` | Process control (queues) |
| `sockets` | Socket communication |
| `zip` | ZIP archives |
| `soap` | SOAP protocol |
| `xsl` | XSL transformations |

## Global Tools

| Tool | Command | Description |
|------|---------|-------------|
| Composer | `composer` | PHP dependency manager |
| Laravel Installer | `laravel new` | Create Laravel projects |
| Laravel Envoy | `envoy` | Deployment scripting |
| PHPUnit | `phpunit` | Testing framework |
| Pest | `pest` | Modern testing framework |
| PHP-CS-Fixer | `php-cs-fixer` | Code style fixer |
| PHP_CodeSniffer | `phpcs` / `phpcbf` | Code standards |

## Environment Variables

Customize PHP settings via environment variables:

| Variable | Default | Description |
|----------|---------|-------------|
| `PHP_OPCACHE_VALIDATE_TIMESTAMPS` | `0` | Set to `1` for development |
| `PHP_OPCACHE_MEMORY_CONSUMPTION` | `256` | OPcache memory (MB) |
| `PHP_OPCACHE_MAX_ACCELERATED_FILES` | `20000` | Max cached files |
| `PHP_OPCACHE_JIT_BUFFER_SIZE` | `128M` | JIT buffer size |

### Development vs Production

```yaml
# docker-compose.yml
services:
  app:
    image: almossaidllc/php-laravel-base:8.3
    environment:
      # Development - enable file watching
      PHP_OPCACHE_VALIDATE_TIMESTAMPS: 1
      
      # Production - disable for performance
      # PHP_OPCACHE_VALIDATE_TIMESTAMPS: 0
```

## Building Images

### Prerequisites

1. Clone this repository
2. Copy `.env.example` to `.env`
3. Add your Docker Hub credentials:

```bash
cp .env.example .env
```

```env
DOCKER_USERNAME=your-dockerhub-username
DOCKER_TOKEN=dckr_pat_xxxxxxxxxxxxx
IMAGE_NAME=php-laravel-base
```

Get your Docker Hub token at: https://hub.docker.com/settings/security

### Add a PHP version or update a patch

[php-versions.sh](php-versions.sh) is the shared list of exact PHP releases used by the local builder, GitHub Actions and the [image smoke tests](tests/README.md).

1. Check the [official PHP releases](https://www.php.net/releases/) and confirm the matching `php:<version>-fpm-alpine` image supports AMD64 and ARM64.
2. Edit `php-versions.sh`. Replace the existing entry for a patch update or append a new branch at the end. Keep one release per branch, ordered from oldest to newest.
3. Test locally with `./build.sh local <version>` and the [smoke tests](tests/README.md#examples). Update the version tables in this README, [Docker Hub README](README-dockerhub.md), and [documentation site](docs/index.html) if needed.
4. Commit and push the change to `main` or `master`. GitHub Actions automatically builds and pushes all configured versions to Docker Hub.

For a manual release, open **Actions → Build and Push Multi-Platform Images → Run workflow**. Leave the version blank to build all configured releases, or enter a minor version (such as `8.6`) or its listed patch (`8.6.1`) to build one branch.

The workflow requires repository secrets `DOCKER_USERNAME` and `DOCKER_TOKEN` with push access to `php-laravel-base`. Pull requests build without publishing. Each published release has a minor tag, patch tag, and commit-specific tag. The newest configured branch also receives `latest` in the same multi-platform build. Check the workflow result and run the smoke tests after publishing.

The Dockerfile also has a fallback version for direct `docker build` calls. Normal local and CI builds supply the exact version from the shared list.

### Build Commands

```bash
# Build PHP 8.6 locally for testing
./build.sh local 8.6

# Build and push PHP 8.6 (AMD64 + ARM64), including latest
./build.sh version 8.6

# Exact patch releases work too
./build.sh version 8.6.1

# Build and push every configured version
./build.sh all

# Rebuild only the highest configured release, including latest
./build.sh latest
```

Other commands (`quick`, `push`, `push-all`) publish local-architecture images. Use the multi-platform `version` or `all` commands for shared production tags.

## Docker Compose Example

```yaml
version: '3.8'

services:
  app:
    image: almossaidllc/php-laravel-base:8.3
    volumes:
      - ./:/var/www/html
    depends_on:
      - mysql
      - redis

  caddy:
    image: caddy:alpine
    ports:
      - "80:80"
      - "443:443"
    volumes:
      - ./:/var/www/html
      - ./Caddyfile:/etc/caddy/Caddyfile

  mysql:
    image: mysql:8.0
    environment:
      MYSQL_DATABASE: laravel
      MYSQL_ROOT_PASSWORD: secret

  redis:
    image: redis:alpine
```

## PHP Configuration

### Default Settings

```ini
memory_limit = 512M
upload_max_filesize = 100M
post_max_size = 100M
max_execution_time = 300
max_input_vars = 5000
realpath_cache_size = 4096K
realpath_cache_ttl = 600
```

### Override Settings

Mount a custom PHP configuration:

```yaml
volumes:
  - ./php-custom.ini:/usr/local/etc/php/conf.d/99-custom.ini
```

## Image Sizes

Approximate sizes from previous builds. New patch releases and PHP 8.6 need measurement.

| Tag | Size |
|-----|------|
| 8.2 | ~380MB |
| 8.3 | ~382MB |
| 8.4 | ~385MB |
| 8.5 | ~355MB |
| 8.6 | Pending measurement |

## Tags

The configured releases below were published upstream on December 17, 2026. See the [PHP changelog](https://www.php.net/ChangeLog-8.php) for the security fixes. The Docker tags are produced by the release builds.

| Tag | PHP Version | Description |
|-----|-------------|-------------|
| `latest` | 8.6.1 | Latest stable |
| `8.6` / `8.6.1` | 8.6.1 | PHP 8.6 |
| `8.5` / `8.5.14` | 8.5.14 | PHP 8.5 |
| `8.4` / `8.4.29` | 8.4.29 | PHP 8.4 |
| `8.3` / `8.3.38` | 8.3.38 | PHP 8.3 (security fixes until Dec 2027) |
| `8.2` / `8.2.37` | 8.2.37 | PHP 8.2 (end of life Dec 31, 2026) |

## Running Tests

```bash
# Run PHPUnit
docker run --rm -v $(pwd):/var/www/html almossaidllc/php-laravel-base:8.3 phpunit

# Run Pest
docker run --rm -v $(pwd):/var/www/html almossaidllc/php-laravel-base:8.3 pest

# Run with coverage
docker run --rm -v $(pwd):/var/www/html almossaidllc/php-laravel-base:8.3 \
    pest --coverage
```

## Security

- Run as non-root user: `USER appuser`
- Minimal Alpine base image
- No unnecessary packages
- Regular security updates via base image
- Alpine packages upgraded at build time

### Security Advisories

| Date | CVE | Severity | Fixed in |
|------|-----|----------|----------|
| 2026-10-21 | [CVE-2026-109618](https://github.com/php/php-src/security/advisories/GHSA-w8hw-w9fx-j79w) (RCE via OOM corruption) | Critical | 8.2.35, 8.3.36, 8.4.27, 8.5.12 |
| 2026-10-21 | [CVE-2026-109619](https://github.com/php/php-src/security/advisories/GHSA-6wmf-4rv5-p3rp) (RCE via stale global state) | Critical | 8.2.35, 8.3.36, 8.4.27, 8.5.12 |

Both vulnerabilities allow unauthenticated remote code execution against PHP-FPM. Re-pull your
tag (`docker pull almossaidllc/php-laravel-base:<tag>`) and rebuild images built on top of it.
Verify with `docker run --rm almossaidllc/php-laravel-base:8.4 php -v`.

## Troubleshooting

### Docker Engine Unavailable

If a build fails with `failed to connect to the docker API`, check that your Docker engine is running and that the active context points to it.

```bash
# macOS with OrbStack
orbctl start

# Check the Docker connection and the available contexts
docker version
docker context ls

# Bootstrap the multi-platform builder
./build.sh setup
```

For Docker Desktop, start the application and wait for the engine to become ready. Then retry `./build.sh all` or build a specific PHP version. The build script checks the engine and builder before launching a build.

### Multi-Platform Build Driver Error

If Docker reports `Multi-platform build is not supported for the docker driver`, it has selected a builder using the default `docker` driver. The script explicitly selects `multiplatform-builder`, which uses the `docker-container` driver, for every multi-platform build.

```bash
# Check the named builder and its supported platforms without building an image
docker buildx inspect multiplatform-builder

# Resume with PHP 8.6 if that was the only failed version
./build.sh version 8.6
```

The `version` command publishes the chosen minor and patch tags, and also publishes `latest` when that version is the newest configured release.

### PHP 8.6 Extension Installation (`pecl: not found`)

The official PHP 8.6 Docker image no longer includes PECL. The Dockerfile compiles Redis and Imagick from pinned, checksum-verified source archives when PECL is unavailable. Redis uses `6.4.0RC3` and Imagick uses an upstream development revision containing the PHP 8.6 compatibility fix until compatible stable extension releases are available. These are pre-release extension sources. Revisit the pins when the maintainers publish compatible stable releases.

The extension installation also checks that both modules load after build dependencies are removed. See [Redis releases](https://pecl.php.net/package/redis) and [Imagick source](https://github.com/Imagick/imagick).

### Image Only Available for arm64 (Apple Silicon) / amd64

**Problem:** When deploying on a different architecture, you get an error like:
```
image with reference almossaidllc/php-laravel-base:8.4 was found but does not match the specified platform
```

**Cause:** The image was built/pushed using `quick` or `push` commands, which only build for your local architecture.

**Solution:** Rebuild the image for multi-platform support:

```bash
# Rebuild a specific version for both amd64 and arm64
./build.sh rebuild-multiarch 8.4

# Or rebuild all versions
./build.sh all
```

**Prevention:** Always use `version` or `all` commands for production builds:
```bash
# ✅ Correct - Multi-platform build
./build.sh version 8.4

# ❌ Avoid - Single platform only
./build.sh quick 8.4
```

**Verify Multi-Platform Support:**
```bash
docker buildx imagetools inspect almossaidllc/php-laravel-base:8.4
```

This should show both `linux/amd64` and `linux/arm64` in the output.

## License

MIT License

## Contributing

1. Fork the repository
2. Create your feature branch
3. Commit your changes
4. Push to the branch
5. Create a Pull Request

## Author

**Abdelilah EZZOUINI**  
📧 abdelilah.ezzouini@gmail.com
