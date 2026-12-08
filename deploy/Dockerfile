# syntax=docker/dockerfile:1.7
# One Dockerfile, one image per role, one build per release.
# Build context requirements:
#   - public/build/manifest.json exists (CI builds assets once, natively)
#   - no .env is baked into the image; runtime env comes from compose env_file
#   - vendor/ is NOT in the context (built in the vendor stage)
#
# CI builds: docker build --target frankenphp -t ...:web .
#           docker build --target worker     -t ...:worker .

ARG PHP_VERSION=8.5

# ---------------------------------------------------------------------------
# Stage 1: vendor
# Runs on the builder's native platform. Pure PHP plus the optimized autoloader,
# architecture independent, so a multi-arch build does not pay for Composer
# under QEMU.
# ---------------------------------------------------------------------------
FROM --platform=$BUILDPLATFORM serversideup/php:${PHP_VERSION}-cli-alpine AS vendor
USER root
WORKDIR /app

COPY composer.json composer.lock ./
COPY app/ app/
COPY artisan .
COPY bootstrap/ bootstrap/
COPY routes/ routes/
# Assets are built by CI, never by this image. Fail loudly if they are missing.
COPY --link public/build/ public/build/

# Build-time environment only. The real .env is supplied at runtime through
# compose env_file and is never baked into an image.
ENV APP_ENV=production \
    APP_KEY=base64:dummydummydummydummydummydummydummy= \
    APP_DEBUG=false \
    DB_CONNECTION=sqlite \
    CACHE_STORE=array \
    SESSION_DRIVER=array \
    QUEUE_CONNECTION=sync
ENV COMPOSER_CACHE_DIR=/tmp/cache

# Optional secret for private Composer repositories.
#   docker build --secret id=composer_auth,env=COMPOSER_AUTH ...
RUN --mount=type=secret,id=composer_auth \
    if [ -f /run/secrets/composer_auth ]; then \
        export COMPOSER_AUTH="$(cat /run/secrets/composer_auth)"; \
    fi; \
    composer install --no-dev --prefer-dist --no-interaction --no-scripts \
        --ignore-platform-req=ext-intl

RUN mkdir -p storage/framework/cache/data \
             storage/framework/sessions \
             storage/framework/views \
             storage/logs \
             storage/app/public \
             storage/app/private \
    && chmod -R 775 storage bootstrap/cache \
    && rm -f /root/.composer/auth.json /app/.composer/auth.json

COPY --link config/ config/
COPY --link database/ database
COPY --link storage/ storage

# ---------------------------------------------------------------------------
# Stage 2: worker (CLI)
# ---------------------------------------------------------------------------
FROM serversideup/php:${PHP_VERSION}-cli-alpine AS worker
USER root
WORKDIR /app

RUN install-php-extensions bcmath intl gd pdo_pgsql pdo_mysql redis \
    && apk add --no-cache curl

COPY --link app/ app/
COPY --link bootstrap/ bootstrap/
COPY --link config/ config/
COPY --link routes/ routes/
COPY --link database/ database/
COPY --link resources/ resources/
COPY --link artisan .
COPY --link composer.json .
COPY --link public/build/ public/build
COPY --from=vendor /app/vendor /app/vendor

# serversideup reads conf.d AFTER php.ini; a zzzz- prefixed file wins.
COPY php-prod.ini /usr/local/etc/php/conf.d/zzzz-app.ini
ENV PHP_OPCACHE_ENABLE=1

# Warm the package manifest now so the first process does not pay for it.
# Runs before chown so generated caches are owned by the runtime user.
RUN mkdir -p storage/bootstrap/cache \
             storage/framework/cache/data \
             storage/framework/sessions \
             storage/framework/views \
             storage/logs \
    && touch database/database.sqlite \
    && php artisan package:discover --ansi \
    && chown -R www-data:www-data /app \
    && chmod -R 775 storage bootstrap/cache

USER www-data
CMD ["sh", "-c", "php artisan view:clear && php artisan optimize && php artisan queue:work --tries=3 --sleep=1"]

# ---------------------------------------------------------------------------
# Stage 3: web (FrankenPHP / Octane)
# ---------------------------------------------------------------------------
FROM serversideup/php:${PHP_VERSION}-frankenphp-alpine AS frankenphp
USER root
WORKDIR /app

RUN install-php-extensions bcmath intl gd pdo_pgsql pdo_mysql redis \
    && apk add --no-cache curl

COPY --link app/ app/
COPY --link bootstrap/ bootstrap/
COPY --link config/ config/
COPY --link routes/ routes/
COPY --link database/ database/
COPY --link resources/ resources/
COPY --link artisan .
COPY --link composer.json .
COPY --from=vendor /app/vendor /app/vendor
COPY --link public/ public/

RUN test -f /app/public/build/manifest.json

# Build-time guard: fail the BUILD, not the deploy, when FrankenPHP is below
# the floor laravel/octane requires. Octane otherwise tries to replace its own
# binary as www-data and crash-loops the container.
COPY check-frankenphp-floor.sh /usr/local/bin/check-frankenphp-floor
RUN chmod +x /usr/local/bin/check-frankenphp-floor && check-frankenphp-floor

COPY php-prod.ini /usr/local/etc/php/conf.d/zzzz-app.ini
ENV PHP_OPCACHE_ENABLE=1

COPY Caddyfile .
COPY entrypoint.sh .

RUN mkdir -p storage/bootstrap/cache \
             storage/framework/cache/data \
             storage/framework/sessions \
             storage/framework/views \
             storage/logs \
    && touch database/database.sqlite \
    && php artisan package:discover --ansi \
    && chown -R www-data:www-data /app /data/caddy /config/caddy \
    && chmod -R 775 storage bootstrap/cache \
    && chmod +x /app/entrypoint.sh

USER www-data
ENTRYPOINT ["/app/entrypoint.sh"]
