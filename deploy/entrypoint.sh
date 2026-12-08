#!/bin/sh
set -e

# Named volumes can carry stale permissions across container recreations.
chown -R www-data:www-data /app/storage 2>/dev/null || true

php artisan view:clear

# Serve /storage/* uploads. Idempotent across restarts.
if [ ! -L /app/public/storage ] && [ ! -e /app/public/storage ]; then
    php artisan storage:link
fi

php artisan optimize

# --workers only works because the Caddyfile feeds CADDY_SERVER_WORKER_DIRECTIVE
# into a frankenphp worker block. --max-requests recycles workers to cap the
# blast radius of slow memory leaks.
exec php artisan octane:frankenphp \
    --host=0.0.0.0 \
    --port=80 \
    --workers="${OCTANE_WORKERS:-6}" \
    --log-level=error \
    --max-requests=1000 \
    --caddyfile /app/Caddyfile
