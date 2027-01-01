#!/bin/sh
set -e
[ -f vendor/autoload.php ] || composer install --no-interaction --prefer-dist
mkdir -p storage/framework/cache storage/framework/sessions storage/framework/views storage/logs bootstrap/cache
php artisan config:clear
php artisan package:discover
for i in $(seq 1 60); do
  if php artisan db:table kategori >/dev/null 2>&1; then break; fi
  if [ "$i" = 60 ]; then echo "Tabel kategori belum tersedia"; exit 1; fi
  sleep 2
done
php artisan migrate --force
php artisan db:seed --force
php artisan filament:upgrade
exec frankenphp php-server --root public/ --listen :8080
