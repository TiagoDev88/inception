# User documentation

## Services

| Service | What it does |
|---|---|
| NGINX | Receives the visitors over HTTPS, on port 443 |
| WordPress | The website and its administration panel |
| MariaDB | Stores the posts, pages, comments and users |

## Start and stop

Run these commands in the project folder:

| Command | Result |
|---|---|
| `make` | Starts the project |
| `make down` | Stops the project and keeps the data |

Warning: `make fclean` and `make re` delete the website and the database.

## Access

- Website: `https://tfilipe-.42.fr`
- Administration panel: `https://tfilipe-.42.fr/wp-admin`

The browser shows a warning because the certificate is self-signed.
Accept it to continue.

If the address is not found, check that `/etc/hosts` contains the line
`127.0.0.1 tfilipe-.42.fr`.

## Credentials

| What | Where |
|---|---|
| User names | `srcs/.env` |
| WordPress passwords | `secrets/credentials.txt` |
| Database password | `secrets/db_password.txt` |
| Database root password | `secrets/db_root_password.txt` |

These files are private and must never be added to Git.

### Change a password

In the administration panel, open Users, edit the user and set a new password.
Changing `credentials.txt` after the installation has no effect.

To change the database passwords, see [DEV_DOC.md](DEV_DOC.md).

## Check that everything works

1. Run `docker ps`. The containers `nginx`, `wordpress` and `mariadb` must be `Up`,
   and `mariadb` must also be `healthy`.
2. Open the website. The home page must appear.
3. Run `curl -k https://tfilipe-.42.fr`. It must print the HTML of the home page.
4. Run `curl http://tfilipe-.42.fr`. It must fail, because only HTTPS is available.
5. If something fails, read the messages of that service, for example
   `docker logs mariadb`.
