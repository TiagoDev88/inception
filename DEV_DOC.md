# Developer documentation

## Set up the environment

### Prerequisites

- A Linux virtual machine (this project was made on Debian)
- Docker with the Compose plugin
- `make`, `git` and `sudo`
- A user that can run `docker` (for example, in the `docker` group)

### Get the project

```bash
git clone <repository-url> inception
cd inception
```

Run all the commands of this document in this folder.

The login `tfilipe-` is written in some files. To use another login, change:

- the data path `/home/tfilipe-/data`, in the `Makefile` and in `srcs/docker-compose.yml`
- the domain, in `srcs/.env` and in `srcs/requirements/nginx/conf/nginx.conf`

### Project structure

| Path | Content |
|---|---|
| `Makefile` | Commands to build, start and clean the project |
| `secrets/` | Passwords (Git only has the `.example` files) |
| `srcs/.env` | Configuration (Git only has `.env.example`) |
| `srcs/docker-compose.yml` | Services, network, volumes and secrets |
| `srcs/requirements/<service>/Dockerfile` | How the image of the service is built |
| `srcs/requirements/<service>/conf/` | Configuration file of the service |
| `srcs/requirements/<service>/tools/` | Start script (MariaDB and WordPress) |

### Configuration files

`srcs/.env` holds the configuration that is not secret. Create it from the example:

```bash
cp srcs/.env.example srcs/.env
```

Then replace every `change_me` value:

| Variable | Use |
|---|---|
| `DOMAIN_NAME` | Domain of the website and of the certificate |
| `MYSQL_DATABASE`, `MYSQL_USER` | Database name and its user |
| `WP_TITLE` | Title of the website |
| `WP_ADMIN_USER`, `WP_ADMIN_EMAIL` | WordPress administrator (the name must not contain `admin`) |
| `WP_USER`, `WP_USER_EMAIL` | Second WordPress user, with the author role |

### Secrets

Create the password files from the examples:

```bash
cp secrets/db_password.txt.example secrets/db_password.txt
cp secrets/db_root_password.txt.example secrets/db_root_password.txt
cp secrets/credentials.txt.example secrets/credentials.txt
```

Replace every `change_me` value:

| File | Content | Used by |
|---|---|---|
| `db_password.txt` | Password of `MYSQL_USER` | MariaDB and WordPress |
| `db_root_password.txt` | Password of the database root user | MariaDB |
| `credentials.txt` | `WP_ADMIN_PASSWORD=` and `WP_USER_PASSWORD=`, one per line | WordPress |

Do not use `'` or `\` in the two database passwords, because the MariaDB script writes
them inside an SQL command.

Git ignores the real files. Each container only receives the secrets it needs, as
files in `/run/secrets`.

To check that no example value was left, run this command. It must print nothing:

```bash
grep -rn change_me srcs/.env secrets/*.txt
```

### Domain

Add this line to `/etc/hosts`:

```
127.0.0.1 tfilipe-.42.fr
```

## Build and launch

| Command | What it does |
|---|---|
| `make` | Creates the data folders, builds the images and starts the containers |
| `make down` | Stops and removes the containers and the network |
| `make clean` | Also removes the images and the Docker volumes, keeps the data on disk |
| `make fclean` | Also deletes the data on disk |
| `make re` | Runs `fclean`, then builds and starts everything again |

The `Makefile` calls Docker Compose. Without `make`, the same start is:

```bash
mkdir -p /home/tfilipe-/data/mariadb /home/tfilipe-/data/wordpress
docker compose -f srcs/docker-compose.yml up -d --build
```

### What happens on the first start

1. Compose builds the three images and creates the network and the volumes.
2. MariaDB creates its system tables, the database and the WordPress user.
3. When the MariaDB health check passes, WordPress starts. Its script downloads
   WordPress, creates `wp-config.php`, installs the website and creates the two users.
4. NGINX starts and receives the requests on port 443. Its certificate was created when
   the image was built.

If the WordPress installation fails in the middle, read `docker logs wordpress`, fix the
problem and run `make re`. The script does not install again if `wp-config.php` exists.
`make re` deletes all the data.

## Manage the containers and volumes

| Command | What it does |
|---|---|
| `docker compose -f srcs/docker-compose.yml ps` | Shows the state of the services |
| `docker compose -f srcs/docker-compose.yml logs -f` | Follows the messages of all the services (`Ctrl+C` to leave) |
| `docker logs mariadb` | Shows the messages of a container |
| `docker exec -it wordpress bash` | Opens a shell inside a container |
| `docker compose -f srcs/docker-compose.yml restart nginx` | Restarts one service |
| `docker exec -it mariadb mariadb -u root -p` | Opens the database as root (asks for the root password) |
| `docker exec nginx nginx -t` | Checks the NGINX configuration |
| `docker volume ls` | Lists the volumes |
| `docker volume inspect inception_wp_data` | Shows where a volume stores its data |
| `docker network inspect inception_inception` | Shows the containers in the network |

After changing a Dockerfile, a script or a configuration file, run `make` again.
Compose rebuilds the image and recreates the container.

### Look inside the database

After opening the database as root, with the database name from `.env` (here,
`wordpress`):

```sql
SHOW DATABASES;
USE wordpress;
SHOW TABLES;
SELECT user_login FROM wp_users;
EXIT;
```

### Change the database passwords

Edit the file in `secrets/`, then run `make down` and `make`. The MariaDB script sets
both passwords on every start.

WordPress keeps its own copy of the database password in `wp-config.php`. After
changing `db_password.txt`, update that copy too:

```bash
docker exec wordpress sh -c 'wp config set DB_PASSWORD "$(cat /run/secrets/db_password)" --path=/var/www/html --allow-root --quiet'
```

## Data and persistence

| Volume | Folder in the container | Folder on the host |
|---|---|---|
| `inception_db_data` | `/var/lib/mysql` | `/home/tfilipe-/data/mariadb` |
| `inception_wp_data` | `/var/www/html` | `/home/tfilipe-/data/wordpress` |

The data is stored on the host, outside the containers, so it stays when a container
is removed or rebuilt. On the next start, the scripts find the existing data and do
not install again. Only `make fclean` and `make re` delete it.

They are named volumes. The `driver_opts` in `srcs/docker-compose.yml` tell Docker to
store their data in these folders, which the `Makefile` creates before the first start.
To check the path, look at `device` in the output of:

```bash
docker volume inspect inception_db_data inception_wp_data
```

NGINX and WordPress share `wp_data`: NGINX reads the static files and php-fpm runs
the PHP files.
