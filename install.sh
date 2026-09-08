#!/usr/bin/env bash
# One-shot Magento Open Source installer for this compose stack.
# Prerequisite: ./src/auth.json with your Adobe Commerce Marketplace keys.
set -euo pipefail
cd "$(dirname "$0")"
set -a; . ./.env; set +a

if [ ! -f src/auth.json ]; then
  echo "ERROR: create src/auth.json first (see README)." >&2
  exit 1
fi

echo ">> Starting services..."
docker compose up -d db opensearch redis rabbitmq mailpit

run() { docker compose run --rm -w /var/www/html phpfpm "$@"; }

if [ ! -f src/composer.json ]; then
  echo ">> Downloading Magento ${MAGENTO_VERSION} (this takes a while)..."
  run composer create-project --no-install \
    --repository-url=https://repo.magento.com/ \
    magento/project-community-edition="${MAGENTO_VERSION}" /tmp/magento
  run bash -c 'cp -a /tmp/magento/. /var/www/html/ && rm -rf /tmp/magento'
  run composer install
fi

echo ">> Running setup:install..."
run bin/magento setup:install \
  --base-url="${BASE_URL}" \
  --db-host=db --db-name="${DB_NAME}" --db-user="${DB_USER}" --db-password="${DB_PASSWORD}" \
  --admin-firstname=Admin --admin-lastname=User \
  --admin-email="${ADMIN_EMAIL}" --admin-user="${ADMIN_USER}" --admin-password="${ADMIN_PASSWORD}" \
  --language=en_US --currency=EUR --timezone=Europe/Vienna \
  --use-rewrites=1 \
  --search-engine=opensearch --opensearch-host=opensearch --opensearch-port=9200 \
  --cache-backend=redis --cache-backend-redis-server=redis --cache-backend-redis-db=0 \
  --page-cache=redis --page-cache-redis-server=redis --page-cache-redis-db=1 \
  --session-save=redis --session-save-redis-host=redis --session-save-redis-log-level=4 --session-save-redis-db=2 \
  --amqp-host=rabbitmq --amqp-port=5672 --amqp-user=guest --amqp-password=guest \
  --backend-frontname=admin

run bin/magento deploy:mode:set developer
run bin/magento config:set dev/static/sign 0
run bin/magento indexer:reindex
run bin/magento cache:flush

docker compose up -d
echo ">> Done. Storefront: ${BASE_URL}  Admin: ${BASE_URL}admin"
