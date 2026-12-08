#!/usr/bin/env bash
# Post-deploy hook. Called by deploy.sh after migrations, before /up gate.
# Keep it idempotent and fast; it runs on every deploy.
set -euo pipefail

compose() { docker compose -f "${COMPOSE_FILE:-/srv/apps/${APP:-app}/compose.yaml}" "$@"; }

# Warm caches so the first user request does not pay for them.
compose exec -T web php artisan optimize:clear
compose exec -T web php artisan config:cache
compose exec -T web php artisan route:cache
compose exec -T web php artisan view:cache

# Optional: verify a critical third-party dependency is reachable with the
# production credentials. Fail the deploy when it is not, instead of finding
# out from a background job three days later.
# compose exec -T web php artisan app:health-externals
