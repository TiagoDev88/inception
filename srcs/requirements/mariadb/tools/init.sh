#!/bin/bash
# -----------------------------------------------------------------------------
# MariaDB entrypoint
#
# On the first start (empty volume) it:
#   1. creates the MariaDB system tables,
#   2. creates the WordPress database and its user,
#   3. sets the root password.
# On every start it then runs the MariaDB server in the foreground as PID 1.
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

# First start only: if the WordPress database folder does not exist yet,
# the volume is new and the database must be initialised.
# On later starts the data is already in the volume, so this is skipped.
if [ ! -d "/var/lib/mysql/${MYSQL_DATABASE}" ]; then

    # Create the MariaDB system tables in the data directory
    mariadb-install-db --user=mysql --datadir=/var/lib/mysql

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

-- This user only has access to the WordPress database
GRANT ALL PRIVILEGES ON \`${MYSQL_DATABASE}\`.* TO '${MYSQL_USER}'@'%';

-- Give the root user a password
ALTER USER 'root'@'localhost' IDENTIFIED BY '${DB_ROOT_PASSWORD}';

-- Apply the privilege changes
FLUSH PRIVILEGES;
EOF
fi

# Replace this script with the MariaDB server, so the server becomes PID 1
# and runs in the foreground (the container lives as long as it runs)
exec mariadbd --user=mysql
