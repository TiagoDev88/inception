#!/bin/bash
# -----------------------------------------------------------------------------
# MariaDB entrypoint
#
# On the first start (empty volume) it creates the MariaDB system tables.
# On every start it:
#   1. makes sure the WordPress database and its user exist,
#   2. sets the user and root passwords from the current secrets,
#   3. runs the MariaDB server in the foreground as PID 1.
#
# Passwords come from Docker secrets (/run/secrets/...).
# Database and user names come from environment variables (.env):
#   MYSQL_DATABASE, MYSQL_USER
# -----------------------------------------------------------------------------

# Stop the script if any command fails
set -e

# Read the passwords from the Docker secrets
DB_PASSWORD=$(cat /run/secrets/db_password)
DB_ROOT_PASSWORD=$(cat /run/secrets/db_root_password)

# The server needs this folder for its socket file; it does not exist by default
mkdir -p /run/mysqld
chown mysql:mysql /run/mysqld

# First start only: create the system tables if the database folder does not exist.
# The SQL below runs on every start, so the users and passwords always match
# the current secrets.
if [ ! -d "/var/lib/mysql/${MYSQL_DATABASE}" ]; then

    # Create the MariaDB system tables in the data directory
    mariadb-install-db --user=mysql --datadir=/var/lib/mysql
fi

# Run the SQL below in bootstrap mode: the server reads the commands,
# executes them and exits (no network, no need to wait for it)
mariadbd --user=mysql --bootstrap <<EOF
-- Load the privilege tables (not loaded by default in bootstrap mode)
USE mysql;
FLUSH PRIVILEGES;

-- Database used by WordPress
CREATE DATABASE IF NOT EXISTS \`${MYSQL_DATABASE}\`;

-- WordPress user; '%' allows connections from other containers
CREATE USER IF NOT EXISTS '${MYSQL_USER}'@'%' IDENTIFIED BY '${DB_PASSWORD}';

-- Keep the password in sync if the secret changes
ALTER USER '${MYSQL_USER}'@'%' IDENTIFIED BY '${DB_PASSWORD}';

-- This user only has access to the WordPress database
GRANT ALL PRIVILEGES ON \`${MYSQL_DATABASE}\`.* TO '${MYSQL_USER}'@'%';

-- Give the root user a password
ALTER USER 'root'@'localhost' IDENTIFIED BY '${DB_ROOT_PASSWORD}';

-- Apply the privilege changes
FLUSH PRIVILEGES;
EOF

# Replace this script with the MariaDB server, so the server becomes PID 1
# and runs in the foreground (the container lives as long as it runs)
exec mariadbd --user=mysql
