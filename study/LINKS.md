# Links para estudar

Documentação de cada peça do projeto: o que é cada página e o que procurar lá.
Marca `[x]` quando a leres. No README só cito o que consultei mesmo.

## Começar por aqui (os mais importantes)

- [ ] **O que é o php-fpm:** https://www.php.net/manual/en/install.fpm.php
  Página do manual do PHP. Procurar: para que serve o FPM.
- [ ] **WordPress com NGINX:** https://developer.wordpress.org/advanced-administration/server/web-server/nginx/
  Como o NGINX passa os pedidos PHP ao php-fpm. Procurar: `fastcgi_pass` e a ligação ao `listen` do php-fpm. Útil para a Aula 7.
- [ ] **Docker secrets no compose:** https://docs.docker.com/compose/how-tos/use-secrets/
  Como as passwords chegam ao contentor. Procurar: `/run/secrets/`.
- [ ] **Dockerfile, referência:** https://docs.docker.com/reference/dockerfile/
  Todas as instruções. Procurar: `ENTRYPOINT`, `CMD`, `WORKDIR`, `EXPOSE` e "PID 1".

## Docker

- [ ] **Boas práticas do Dockerfile:** https://docs.docker.com/build/building/best-practices/
  Como escrever bons Dockerfiles. Procurar: `apt-get update` junto com o `install`, e o uso do `exec` nos scripts de arranque.

## WordPress e php-fpm (Aula 6)

- [ ] **Requisitos do WordPress:** https://wordpress.org/about/requirements/
  Do que o WordPress precisa: PHP, base de dados e servidor web.
  Nota: recomenda PHP 8.3 ou mais recente. O Debian bookworm traz o 8.2, que também funciona (a página aceita a partir do 7.4).
- [ ] **`wp core download`:** https://developer.wordpress.org/cli/commands/core/download/
  Descarrega os ficheiros do WordPress.
- [ ] **`wp config create`:** https://developer.wordpress.org/cli/commands/config/create/
  Cria o `wp-config.php`. Procurar: `--dbhost` e `--skip-check`.
- [ ] **`wp core install`:** https://developer.wordpress.org/cli/commands/core/install/
  Cria as tabelas e o administrador. Procurar: `--url`, `--admin_user` e `--skip-email`.
- [ ] **`wp user create`:** https://developer.wordpress.org/cli/commands/user/create/
  Cria o segundo utilizador. Procurar: `--role` e `--user_pass`.
- [ ] **Configuração do php-fpm:** https://www.php.net/manual/en/install.fpm.configuration.php
  O significado de cada linha do `www.conf`. Procurar: `listen` e `pm.max_children`.
- [ ] **Comando `php-fpm8.2`:** https://manpages.debian.org/bookworm/php8.2-fpm/php-fpm8.2.8.en.html
  As opções do programa. Procurar: `-F` (`--nodaemonize`), que o mantém em primeiro plano.

## MariaDB (Aula 5)

- [ ] **`mariadb-install-db`:** https://mariadb.com/docs/server/clients-and-utilities/deployment-tools/mariadb-install-db
  Cria as tabelas de sistema. Procurar: `--user` e `--datadir`.
- [ ] **Opções do `mariadbd`:** https://mariadb.com/docs/server/server-management/starting-and-stopping-mariadb/mariadbd-options
  Opções do servidor. Procurar: `--bootstrap`.
- [ ] **Ligações de fora:** https://mariadb.com/docs/server/mariadb-quickstart-guides/mariadb-remote-connection-guide
  Como aceitar ligações de outras máquinas. Procurar: `bind-address`.
- [ ] **`CREATE DATABASE`:** https://mariadb.com/docs/server/reference/sql-statements/data-definition/create/create-database
  Cria a base de dados. Procurar: `IF NOT EXISTS`.
- [ ] **`CREATE USER`:** https://mariadb.com/docs/server/reference/sql-statements/account-management-sql-statements/create-user
  Cria o utilizador. Procurar: `IDENTIFIED BY` e o `%` no nome do host.
- [ ] **`ALTER USER`:** https://mariadb.com/docs/server/reference/sql-statements/account-management-sql-statements/alter-user
  Muda a password de um utilizador que já existe.
- [ ] **`GRANT`:** https://mariadb.com/docs/server/reference/sql-statements/account-management-sql-statements/grant
  Dá permissões. Procurar: `ALL PRIVILEGES`.
- [ ] **`FLUSH PRIVILEGES`:** https://mariadb.com/docs/server/reference/sql-statements/administrative-sql-statements/flush-commands/flush
  Volta a carregar as permissões.

## Scripts oficiais, para comparar

São muito maiores que os meus. Servem para ver a mesma ideia: preparar no arranque e acabar com um `exec`.

- [ ] **WordPress:** https://github.com/docker-library/wordpress/blob/master/docker-entrypoint.sh
- [ ] **MariaDB:** https://github.com/MariaDB/mariadb-docker/blob/master/docker-entrypoint.sh

## Ajuda no terminal (sem internet)

| Comando | Explica |
|---|---|
| `help set` | o `set -e` |
| `help exec` | o `exec` |
| `man grep` | procurar uma linha |
| `man cut` | cortar uma linha pelo `=` |

## Onde cada link é usado

- `init.sh` da MariaDB: fim do [02-mariadb.md](02-mariadb.md)
- `setup.sh` e `www.conf` do WordPress: fim do [03-wordpress.md](03-wordpress.md)
