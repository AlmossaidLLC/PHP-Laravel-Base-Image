# PHP Laravel Base Image

🚀 A production-ready, multi-platform Docker base image optimized for Laravel applications.

> 🔒 **Security update (Oct 22, 2026)**: all tags were rebuilt on the patched PHP releases
> **8.2.35, 8.3.36, 8.4.27 and 8.5.12**, which fix two critical **unauthenticated remote code
> execution** vulnerabilities in PHP (CVE-2026-109618, CVE-2026-109619).
> **Re-pull your tag and rebuild your images.** See [Security](#security) below.

## Quick Start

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

## Tags

| Tag | PHP Version | Notes |
|-----|-------------|-------|
| `latest`, `8.6`, `8.6.1` | 8.6.1 | Newest stable |
| `8.5`, `8.5.14` | 8.5.14 | Active support |
| `8.4`, `8.4.29` | 8.4.29 | Security support |
| `8.3`, `8.3.38` | 8.3.38 | Security fixes until Dec 2027 |
| `8.2`, `8.2.37` | 8.2.37 | ⚠️ PHP 8.2 reaches end of life on Dec 31, 2026 |

- **Minor tags** (`8.4`) always point to the newest patched build of that version, so use them to receive security fixes automatically.
- **Patch tags** (`8.4.29`) specify the exact PHP patch. Pin an image digest for fully reproducible builds.
- `latest` targets **PHP 8.6**.

## Features

✅ **Multi-Platform**: `linux/amd64` + `linux/arm64` on every tag  
✅ **PHP Versions**: 8.2, 8.3, 8.4, 8.5, 8.6
✅ **OPcache + JIT**: Enabled for maximum performance  
✅ **Alpine-based**: Minimal footprint, OS packages upgraded at build time  
✅ **Non-root user**: `appuser` (uid 1000) ready to use  

## Included

**PHP Extensions**: pdo_mysql, pdo_pgsql, mysqli, redis, gd, imagick, intl, mbstring, bcmath, opcache, pcntl, sockets, zip, exif, soap, xsl

**Tools**: Composer, Laravel Installer, Laravel Envoy, PHPUnit, Pest, PHP-CS-Fixer, PHP_CodeSniffer, Supervisor, Node.js/npm

## Usage

```dockerfile
FROM almossaidllc/php-laravel-base:8.6

WORKDIR /var/www/html
COPY . .

RUN composer install --no-dev --optimize-autoloader
RUN chown -R appuser:appgroup storage bootstrap/cache

USER appuser
CMD ["php-fpm"]
```

## Environment Variables

| Variable | Default | Description |
|----------|---------|-------------|
| `PHP_OPCACHE_VALIDATE_TIMESTAMPS` | `0` | Set `1` for dev |
| `PHP_OPCACHE_MEMORY_CONSUMPTION` | `256` | OPcache memory (MB) |
| `PHP_OPCACHE_MAX_ACCELERATED_FILES` | `20000` | Max cached files |
| `PHP_OPCACHE_JIT_BUFFER_SIZE` | `128M` | JIT buffer size |

## Security

### October 2026: critical PHP RCE vulnerabilities

| CVE | Issue | Fixed in |
|-----|-------|----------|
| [CVE-2026-109618](https://github.com/php/php-src/security/advisories/GHSA-w8hw-w9fx-j79w) | RCE via out-of-memory corruption | 8.2.35, 8.3.36, 8.4.27, 8.5.12 |
| [CVE-2026-109619](https://github.com/php/php-src/security/advisories/GHSA-6wmf-4rv5-p3rp) | RCE via stale global state (use-after-free) | 8.2.35, 8.3.36, 8.4.27, 8.5.12 |

Both vulnerabilities affect **PHP-FPM** and can be exploited by an **unauthenticated** request.
All images of this repository published before **Oct 22, 2026** are vulnerable (for example,
the previous `8.3` shipped PHP 8.3.30 and `8.4` shipped PHP 8.4.17). There is no workaround,
so updating is the only fix.

**How to update:**

```bash
# 1. Pull the patched base image
docker pull almossaidllc/php-laravel-base:8.4

# 2. Rebuild your application image without cache
docker build --pull --no-cache -t my-app .

# 3. Verify the PHP version inside your container
docker run --rm my-app php -v
```

The repository provides smoke tests for both `amd64` and `arm64`: PHP version, extensions,
OPcache, php-fpm startup, tools and the non-root user.

## Links

📖 [Documentation](https://github.com/AlmossaidLLC/PHP-Laravel-Base-Image)  
🐛 [Issues](https://github.com/AlmossaidLLC/PHP-Laravel-Base-Image/issues)  
🔐 [PHP Security Advisory](https://www.php.net/archive/2026.php)

## Maintainer

Abdelilah EZZOUINI
