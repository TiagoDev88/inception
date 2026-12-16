# User documentation

This file is for the person who uses or administers the website. The technical
details are in [DEV_DOC.md](DEV_DOC.md).

## Services

The project runs a WordPress website. It has three services, each one in its own
container:

| Service | What it does |
|---|---|
| NGINX | Receives the visitors over HTTPS, on port 443. It is the only way in |
| WordPress | The website and its administration panel |
| MariaDB | The database: stores the posts, pages, comments and users |

## Start and stop

Open a terminal in the project folder (the one with the `Makefile`) and run:

| Command | Result |
|---|---|
| `make` | Starts the project |
| `make down` | Stops the project and keeps the data |

The first start takes a few minutes, because it builds everything and installs
WordPress. The next ones are much faster.

After a reboot of the virtual machine, the website starts again by itself, unless it
was stopped with `make down`. In that case, run `make`.

**Warning:** `make fclean` and `make re` delete the website and the database.

## Access

| Page | Address |
|---|---|
| Website | `https://tfilipe-.42.fr` |
| Administration panel | `https://tfilipe-.42.fr/wp-admin` |

Open the address in a browser inside the virtual machine. It must start with
`https://`, because `http://` does not work.

The browser shows a warning because the certificate is self-signed. Accept it to
continue (in Firefox: Advanced, then Accept the Risk and Continue).

If the address is not found, check that `/etc/hosts` contains the line
`127.0.0.1 tfilipe-.42.fr`.

### Users

The website has two users. Both log in at the administration panel address:

| User | Name in `srcs/.env` | What it can do |
|---|---|---|
| Administrator | `WP_ADMIN_USER` | Everything: pages, users, comments and settings |
| Author | `WP_USER` | Write and publish its own posts, and comment |

## Credentials

The credentials are in files inside the project folder:

| What | Where |
|---|---|
| User names | `srcs/.env` |
| WordPress passwords | `secrets/credentials.txt` |
| Database password | `secrets/db_password.txt` |
| Database root password | `secrets/db_root_password.txt` |

In `credentials.txt`, `WP_ADMIN_PASSWORD` belongs to the administrator and
`WP_USER_PASSWORD` to the author.

These files are private and must never be added to Git.

### Change a WordPress password

1. Log in to the administration panel as the administrator.
2. Open Users and click on the user.
3. Click on Set New Password, write the new one and click on the update button.

`credentials.txt` is only used when WordPress is installed. Changing it later has no
effect, and it does not show passwords changed in the panel.

### Change a database password

This needs an extra step in WordPress. See
[Change the database passwords](DEV_DOC.md#change-the-database-passwords).

## Check that everything works

1. Run `docker ps`. The containers `nginx`, `wordpress` and `mariadb` must be `Up`,
   and `mariadb` must also be `healthy`.
2. Open the website. The home page must appear, not the WordPress installation page.
3. Run `curl -k https://tfilipe-.42.fr`. It must print the HTML of the home page.
4. Run `curl http://tfilipe-.42.fr`. It must fail, because only HTTPS is available.

### If something fails

| Problem | What to do |
|---|---|
| A container is missing | Run `make` |
| A container keeps restarting | Read its messages, for example `docker logs mariadb` |
| The address is not found | Check `/etc/hosts` (see [Access](#access)) |
| "Error establishing a database connection" | Run `docker ps` and `docker logs mariadb`. If the database password was changed, see [DEV_DOC.md](DEV_DOC.md#change-the-database-passwords) |
