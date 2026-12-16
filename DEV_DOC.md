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

If the WordPress installation fails (for example, because of an invalid email in `.env`),
the container restarts and tries again. Read `docker logs wordpress`, fix the problem and
run `make`.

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
SELECT comment_author, comment_content FROM wp_comments;
EXIT;
```

### Change the database passwords

Edit the file in `secrets/`, then run `make down` and `make`. The MariaDB script sets
both passwords on every start.

WordPress keeps its own copy of the database password in `wp-config.php`. When that copy
is wrong, WordPress cannot connect, so its script creates `wp-config.php` again with the
new password. The website content stays the same.

## Check the project

| Command | Correct result |
|---|---|
| `curl -k https://tfilipe-.42.fr` | Shows the HTML of the website |
| `curl http://tfilipe-.42.fr` | Fails, because port 80 is closed |
| `curl -k --tls-max 1.1 https://tfilipe-.42.fr` | Fails, because TLS 1.1 is refused |
| `git ls-files srcs secrets` | Shows no `srcs/.env` and no `secrets/*.txt`, only their `.example` files |

To check that TLS 1.2 and TLS 1.3 work, run these commands. They must print
`New, TLSv1.2` and `New, TLSv1.3`:

```bash
openssl s_client -connect tfilipe-.42.fr:443 -tls1_2 </dev/null 2>/dev/null | grep "Cipher is"
openssl s_client -connect tfilipe-.42.fr:443 -tls1_3 </dev/null 2>/dev/null | grep "Cipher is"
```

## Change a port

The new port must be free. After editing the files, always run `make down` and then `make`.
The website data stays the same.

### NGINX (443 to 8443)

1. In `srcs/docker-compose.yml`, change the port to `"8443:443"` (host : container).
2. Run `make down` and `make`.
3. WordPress keeps its own address in the database, so give it the new one:

```bash
docker exec wordpress wp option update home https://tfilipe-.42.fr:8443 --allow-root
docker exec wordpress wp option update siteurl https://tfilipe-.42.fr:8443 --allow-root
```

Open `https://tfilipe-.42.fr:8443`. To go back to 443, do the same steps with `"443:443"`
and the address without `:8443`.

### WordPress (9000 to 9001)

1. In `srcs/requirements/wordpress/conf/www.conf`, write `listen = 9001`.
2. In `srcs/requirements/nginx/conf/nginx.conf`, write `fastcgi_pass wordpress:9001;`.
3. In `srcs/requirements/wordpress/Dockerfile`, write `EXPOSE 9001` (only information).
4. Run `make down` and `make`.

### MariaDB (3306 to 3307)

1. In `srcs/requirements/mariadb/conf/50-server.cnf`, write `port = 3307`.
2. In `srcs/requirements/wordpress/tools/setup.sh`, write `--dbhost="mariadb:3307"`.
3. In `srcs/requirements/mariadb/Dockerfile`, write `EXPOSE 3307` (only information).
4. Run `make down` and `make`, then wait some seconds. WordPress creates its
   `wp-config.php` again with the new port.

## Manual Docker commands (without Compose)

Compose runs all of this for us. This section does the same work by hand, with one
command for each step. It is useful to learn and to find problems. To use the project,
run `make`.

Before starting, run `make down`, because both ways use the same container names and
port 443. The configuration files, the secrets and the domain must be ready.

### Start the project by hand

1. Build the images. The last argument is the folder with the `Dockerfile`:

```bash
docker build -t mariadb:1.0 srcs/requirements/mariadb
docker build -t wordpress:1.0 srcs/requirements/wordpress
docker build -t nginx:1.0 --build-arg DOMAIN_NAME=tfilipe-.42.fr srcs/requirements/nginx
```

2. Create the network:

```bash
docker network create --driver bridge inception
```

3. Create the data folders and the volumes:

```bash
mkdir -p /home/tfilipe-/data/mariadb /home/tfilipe-/data/wordpress
docker volume create --driver local --opt type=none --opt o=bind --opt device=/home/tfilipe-/data/mariadb db_data
docker volume create --driver local --opt type=none --opt o=bind --opt device=/home/tfilipe-/data/wordpress wp_data
```

4. Start MariaDB:

```bash
docker run -d --name mariadb --network inception --restart unless-stopped \
    --env-file srcs/.env \
    -v "$PWD/secrets/db_password.txt:/run/secrets/db_password:ro" \
    -v "$PWD/secrets/db_root_password.txt:/run/secrets/db_root_password:ro" \
    -v db_data:/var/lib/mysql \
    mariadb:1.0
```

5. Wait until the last messages of MariaDB contain `ready for connections`. In Compose,
   the health check and `depends_on` do this:

```bash
docker logs mariadb
```

6. Start WordPress. The first time, it needs some seconds to install the website:

```bash
docker run -d --name wordpress --network inception --restart unless-stopped \
    --env-file srcs/.env \
    -v "$PWD/secrets/db_password.txt:/run/secrets/db_password:ro" \
    -v "$PWD/secrets/credentials.txt:/run/secrets/credentials:ro" \
    -v wp_data:/var/www/html \
    wordpress:1.0
```

7. Start NGINX, the only container with an open port:

```bash
docker run -d --name nginx --network inception --restart unless-stopped \
    -p 443:443 \
    -v wp_data:/var/www/html \
    nginx:1.0
```

Open `https://tfilipe-.42.fr`.

| Option | Meaning | In `docker-compose.yml` |
|---|---|---|
| `-d` | Runs in the background | `up -d` |
| `--name` | Name of the container, also its address in the network | `container_name` |
| `--network` | Network of the container | `networks` |
| `--restart unless-stopped` | Starts again after a failure or a reboot | `restart` |
| `--env-file` | Reads the variables from a file | `env_file` |
| `-p 443:443` | Opens a port, `host:container` | `ports` |
| `-v db_data:/var/lib/mysql` | Mounts a volume, `volume:folder` | `volumes` |
| `-v .../secrets/...:/run/secrets/...:ro` | Mounts a password file, read-only | `secrets` |

### Stop and remove everything by hand

The order matters: Docker does not remove an image, a volume or a network in use.

```bash
docker stop nginx wordpress mariadb
docker rm nginx wordpress mariadb
docker network rm inception
docker volume rm db_data wp_data
docker rmi nginx:1.0 wordpress:1.0 mariadb:1.0
```

The website data stays in `/home/tfilipe-/data`. Run `make` to go back to Compose.

### Commands for one container

They work for containers started by hand or by Compose. Change `nginx` to the name of
the container you want.

| Command | What it does |
|---|---|
| `docker ps` | Lists the running containers |
| `docker ps -a` | Also lists the stopped containers |
| `docker stop nginx` | Stops a container, without removing it |
| `docker start nginx` | Starts the same container again |
| `docker restart nginx` | Stops and starts it |
| `docker rm nginx` | Removes a stopped container |
| `docker rm -f nginx` | Stops and removes a container |
| `docker logs -f nginx` | Follows its messages (`Ctrl+C` to leave) |
| `docker exec -it nginx bash` | Opens a shell inside it (`exit` to leave, the container keeps running) |
| `docker exec nginx ls /etc/nginx` | Runs one command inside it |
| `docker exec nginx cat /proc/1/comm` | Shows the name of its PID 1, the main process |
| `docker top nginx` | Lists its processes, with their PID on the host |
| `docker inspect -f '{{.State.Pid}}' nginx` | Shows the PID of its main process on the host |
| `docker inspect nginx` | Shows all its details |
| `docker stats --no-stream` | Shows the CPU and memory in use |

The main process is PID 1 inside the container, but has another PID on the host. When
it ends, the container stops.

### Commands for images, networks and volumes

| | Images | Networks | Volumes |
|---|---|---|---|
| Create | `docker build -t <name>:<tag> <folder>` | `docker network create <name>` | `docker volume create <name>` |
| List | `docker images` | `docker network ls` | `docker volume ls` |
| Details | `docker image inspect <name>:<tag>` | `docker network inspect <name>` | `docker volume inspect <name>` |
| Remove | `docker rmi <name>:<tag>` | `docker network rm <name>` | `docker volume rm <name>` |

Compose puts the project name before the names of the network and the volumes. With
`make`, they are `inception_inception`, `inception_db_data` and `inception_wp_data`.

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
