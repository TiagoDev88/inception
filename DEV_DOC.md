# Developer documentation

## Set up the environment

### Prerequisites

- A Linux virtual machine (this project was made on Debian)
- Docker with the Compose plugin
- `make`, `git` and `sudo`
- A user that can run `docker` (for example, in the `docker` group)

The data path `/home/tfilipe-/data` is written in the `Makefile` and in
`srcs/docker-compose.yml`. To use another login, change it in both files.

### Configuration files

`srcs/.env` holds the configuration that is not secret. Create it from the example:

```bash
cp srcs/.env.example srcs/.env
```

| Variable | Use |
|---|---|
| `DOMAIN_NAME` | Domain of the website and of the certificate |
| `MYSQL_DATABASE`, `MYSQL_USER` | Database name and its user |
| `WP_TITLE` | Title of the website |
| `WP_ADMIN_USER`, `WP_ADMIN_EMAIL` | WordPress administrator (the name must not contain `admin`) |
| `WP_USER`, `WP_USER_EMAIL` | Second WordPress user, with the author role |

### Secrets

```bash
cp secrets/db_password.txt.example secrets/db_password.txt
cp secrets/db_root_password.txt.example secrets/db_root_password.txt
cp secrets/credentials.txt.example secrets/credentials.txt
```

Replace every `change_me` value. Git ignores the real files. Each container only
receives the secrets it needs, as files in `/run/secrets`.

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

## Manage the containers and volumes

| Command | What it does |
|---|---|
| `docker compose -f srcs/docker-compose.yml ps` | Shows the state of the services |
| `docker logs mariadb` | Shows the messages of a container |
| `docker exec -it wordpress bash` | Opens a shell inside a container |
| `docker exec -it mariadb mariadb -u root -p` | Opens the database as root |
| `docker exec nginx nginx -t` | Checks the NGINX configuration |
| `docker volume ls` | Lists the volumes |
| `docker volume inspect inception_wp_data` | Shows where a volume stores its data |
| `docker network inspect inception_inception` | Shows the containers in the network |

After changing a Dockerfile, a script or a configuration file, run `make` again.
Compose rebuilds the image and recreates the container.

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

NGINX and WordPress share `wp_data`: NGINX reads the static files and php-fpm runs
the PHP files.
