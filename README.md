# Magento Open Source 2.4.9

Versions (per the Adobe 2.4.9 system requirements): PHP 8.5, nginx 1.30, MariaDB 12.3.4 LTS,
OpenSearch 3, Valkey 9.2.2 (replaces Redis), RabbitMQ 4.3.9, Mailpit 1.35.1

Adobe publishes no ready-to-run Magento image (the source is behind authenticated
Composer repos), so this stack provides the runtime — nginx, PHP-FPM, MariaDB,
OpenSearch, Valkey, RabbitMQ, Mailpit — and installs Magento into `./src`.

The PHP/nginx images are the widely used
[markshust/docker-magento](https://github.com/markshust/docker-magento) ones,
which already carry every extension and ini tweak Magento requires.

## 1. Composer credentials (required)

Create access keys at <https://commercemarketplace.adobe.com/customer/account/>
(*My Access Keys*), then:

    mkdir -p src
    cat > src/auth.json <<'JSON'
    {
      "http-basic": {
        "repo.magento.com": {
          "username": "<PUBLIC_KEY>",
          "password": "<PRIVATE_KEY>"
        }
      }
    }
    JSON

## 2. Install

    ./install.sh

Downloads Magento, runs `setup:install` wired to OpenSearch/Valkey/RabbitMQ, and
switches to developer mode. Expect 15-30 minutes on first run.

- Storefront: http://localhost:8086
- Admin: http://localhost:8086/admin — `admin` / `Admin123!`
- Mailpit: http://localhost:8186
- RabbitMQ UI: http://localhost:8286 (`guest` / `guest`)
- MariaDB: `localhost:33066`

## Day-to-day

    docker compose exec phpfpm bin/magento cache:flush
    docker compose exec phpfpm bin/magento setup:upgrade
    docker compose exec phpfpm composer require <vendor/pkg>

## Notes
- Give Docker Desktop at least 6 GB RAM; OpenSearch alone reserves 512 MB heap.
- On macOS the `./src` bind mount is the main performance bottleneck — enable
  VirtioFS in Docker Desktop.
- Reset everything: `docker compose down -v && rm -rf src/*`
