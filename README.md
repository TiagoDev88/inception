*This project has been created as part of the 42 curriculum by tfilipe-.*

# Inception

## Description

Inception builds a small web infrastructure with Docker. A single command, `make`,
builds and starts three services that work together to run a WordPress website:

| Service | Role |
|---|---|
| NGINX | Only entry point, on port 443, with TLSv1.2 or TLSv1.3 |
| WordPress + php-fpm | Runs the website |
| MariaDB | Stores the database |

The goal is to learn how to take existing programs, put each one in its own container
and connect them, so that the project runs the same way on any machine.

## Instructions

### Requirements

- A Linux virtual machine
- Docker with the Compose plugin
- `make` and `sudo`

### Configuration

Passwords and the `.env` file are not in the repository. Create them from the examples:

```bash
cp srcs/.env.example srcs/.env
cp secrets/db_password.txt.example secrets/db_password.txt
cp secrets/db_root_password.txt.example secrets/db_root_password.txt
cp secrets/credentials.txt.example secrets/credentials.txt
```

Then edit the four files and replace every `change_me` value. The WordPress
administrator name must not contain `admin`.

The domain must point to the local machine. Add this line to `/etc/hosts`:

```
127.0.0.1 tfilipe-.42.fr
```

### Usage

| Command | What it does |
|---|---|
| `make` | Builds the images and starts the containers |
| `make down` | Stops and removes the containers, keeps the data |
| `make clean` | Also removes the images and the Docker volumes, keeps the data |
| `make fclean` | Also deletes the website and the database |
| `make re` | Deletes everything and starts again |

The website is at `https://tfilipe-.42.fr`. The browser shows a warning because the
certificate is self-signed.

More details are in [USER_DOC.md](USER_DOC.md) and [DEV_DOC.md](DEV_DOC.md).

## Project description

### Use of Docker and sources

Each service has its own Dockerfile and runs in its own container. Docker Compose
builds the images and creates the network, the volumes and the secrets.

```
Makefile                  commands to build, start and clean the project
secrets/                  passwords (only the examples are in the repository)
srcs/docker-compose.yml   services, network, volumes and secrets
srcs/.env                 configuration (only the example is in the repository)
srcs/requirements/        one folder per service: Dockerfile, conf/ and tools/
```

### Main design choices

- **Base image:** `debian:bookworm`, the penultimate stable version of Debian.
- **One service per container:** each service runs in the foreground as PID 1. If it
  crashes, the container stops and Docker starts it again (`restart: unless-stopped`).
- **Startup order:** WordPress waits for the MariaDB health check, so the scripts do
  not need a waiting loop.
- **Automatic setup:** WordPress is installed by a script on the first start only.
- **Certificate:** created when the NGINX image is built, so the private key is never
  in the repository.

### Virtual Machines vs Docker

A virtual machine runs its own operating system with its own kernel. A Docker
container shares the kernel of the host, so it is lighter and starts in seconds,
but it is less isolated than a virtual machine.

### Secrets vs Environment Variables

Environment variables hold configuration, such as the domain name. They are defined
in one place (`.env`) and used by the scripts, but `docker inspect` shows them.
Secrets hold sensitive data, such as passwords. Containers read them as files in
`/run/secrets`, so they do not appear in `docker inspect`.

### Docker Network vs Host Network

A Docker network is private: containers reach each other by name, and only published
ports are open to the outside. With the host network, a container shares the network
of the machine, including its ports, with no isolation. This project uses a Docker
network, and only NGINX publishes a port (443).

### Docker Volumes vs Bind Mounts

A volume has a name and is managed by Docker. A bind mount links a path of the host
directly, so Docker does not manage it or know it by name. This project uses named
volumes whose data is stored in `/home/tfilipe-/data`.

## Resources

- [Dockerfile reference](https://docs.docker.com/reference/dockerfile/)
- [Docker Compose: secrets](https://docs.docker.com/compose/how-tos/use-secrets/)
- [PHP-FPM manual](https://www.php.net/manual/en/install.fpm.php)
- [WordPress with NGINX](https://developer.wordpress.org/advanced-administration/server/web-server/nginx/)
- [WP-CLI: `wp core install`](https://developer.wordpress.org/cli/commands/core/install/)
- [MariaDB: `mariadb-install-db`](https://mariadb.com/docs/server/clients-and-utilities/deployment-tools/mariadb-install-db)

### AI usage

AI (Claude) was used as a teacher and assistant:

- **Learning:** step by step lessons about Docker, volumes, networks and each service.
- **Research:** finding the official documentation for each command.
- **Code:** it proposed the Dockerfiles, scripts, configuration files, Compose file and
  Makefile, which I wrote into the project, tested and studied line by line.
- **Review:** finding mistakes in my files and checking the running containers.
- **Documentation:** writing this README from my own answers, and translating it to English.
