#!/bin/bash
set -e

DB_PASSWORD=$(cat /run/secrets/db_password)
WP_ADMIN_PASSWORD=$(grep '^WP_ADMIN_PASSWORD=' /run/secrets/credentials | cut -d= -f2-)
WP_USER_PASSWORD=$(grep '^WP_USER_PASSWORD=' /run/secrets/credentials | cut -d= -f2-)

mkdir -p /run/php

# Install WordPress if it is not installed yet (also retries a failed installation)
if ! wp core is-installed --allow-root 2>/dev/null; then

    wp core download --allow-root --force

    wp config create --allow-root --skip-check --force \
        --dbname="${MYSQL_DATABASE}" \
        --dbuser="${MYSQL_USER}" \
        --dbpass="${DB_PASSWORD}" \
        --dbhost="mariadb:3306"

    wp core install --allow-root --skip-email \
        --url="https://${DOMAIN_NAME}" \
        --title="${WP_TITLE}" \
        --admin_user="${WP_ADMIN_USER}" \
        --admin_password="${WP_ADMIN_PASSWORD}" \
        --admin_email="${WP_ADMIN_EMAIL}"
fi

# Create the second user if it does not exist yet
if ! wp user get "${WP_USER}" --allow-root >/dev/null 2>&1; then
    wp user create --allow-root \
        "${WP_USER}" "${WP_USER_EMAIL}" \
        --role=author \
        --user_pass="${WP_USER_PASSWORD}"
fi

chown -R www-data:www-data /var/www/html
exec php-fpm8.2 -F
