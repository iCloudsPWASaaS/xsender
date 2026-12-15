FROM php:8.2-fpm

RUN apt-get update && apt-get install -y \
    nginx \
    supervisor \
    curl \
    unzip \
    git \
    build-essential \
    pkg-config \
    libvips-dev \
    libpng-dev \
    libzip-dev \
    libonig-dev \
    libxml2-dev \
    && curl -fsSL https://deb.nodesource.com/setup_20.x | bash - \
    && apt-get install -y nodejs \
    && docker-php-ext-install pdo_mysql mbstring gd zip bcmath exif \
    && rm -rf /var/lib/apt/lists/*

COPY --from=composer:2 /usr/bin/composer /usr/bin/composer

WORKDIR /app
COPY . .
RUN rm -f src/.env

RUN cd src \
    && composer install --no-dev --no-interaction --prefer-dist --optimize-autoloader \
    && npm ci --omit=dev \
    && mkdir -p storage/sessions storage/framework/cache storage/framework/sessions storage/framework/views storage/logs bootstrap/cache \
    && chown -R www-data:www-data storage bootstrap/cache

RUN printf "[www]\nclear_env = no\n" > /usr/local/etc/php-fpm.d/zz-env.conf

COPY docker/nginx.conf /etc/nginx/conf.d/default.conf
RUN rm -f /etc/nginx/sites-enabled/default || true
COPY docker/supervisord.conf /etc/supervisord.conf

EXPOSE 80
VOLUME ["/app/src/storage"]

CMD ["sh", "-c", "cd /app/src && mkdir -p storage/sessions storage/framework/cache storage/framework/sessions storage/framework/views storage/logs bootstrap/cache && chown -R www-data:www-data storage bootstrap/cache || true && php artisan config:clear || true && php artisan route:clear || true && exec supervisord -n -c /etc/supervisord.conf"]
