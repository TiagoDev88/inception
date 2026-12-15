# MariaDB: folha para estudar

Estado do código depois da Aula 5. Substitui o que o [apontamento 02](../study/02-mariadb.md) diz sobre o `init.sh`.

## A ideia em 4 frases (é isto que tenho de saber dizer)

1. O Dockerfile instala a MariaDB num Debian bookworm e copia a configuração e o script.
2. O script, **na primeira vez**, cria as tabelas de sistema.
3. **Em todos os arranques**, garante que a base de dados e o utilizador existem e acerta as passwords com os *secrets*.
4. No fim faz `exec mariadbd`, e a MariaDB fica como **PID 1**.

Não preciso de decorar o SQL. Preciso de o ler e dizer o que cada linha faz.

## Dockerfile

| Linha | O que faz |
|---|---|
| `FROM debian:bookworm` | parte do Debian 12, a penúltima versão estável |
| `RUN apt-get update && ... rm -rf /var/lib/apt/lists/*` | descarrega o catálogo, instala a MariaDB e apaga o catálogo, tudo na mesma camada |
| `COPY conf/50-server.cnf ...` | substitui a configuração do Debian pela minha |
| `COPY tools/init.sh ...` e `RUN chmod +x` | copia o script e dá permissão para o executar |
| `EXPOSE 3306` | só informa a porta, não a abre |
| `ENTRYPOINT ["/usr/local/bin/init.sh"]` | o que corre quando o contentor arranca |

## 50-server.cnf

| Linha | O que faz |
|---|---|
| `[mysqld]` | opções do servidor |
| `user = mysql` | não corre como root |
| `datadir = /var/lib/mysql` | onde ficam os dados (é o volume) |
| `socket = /run/mysqld/mysqld.sock` | ligações de dentro do contentor |
| `port = 3306` | porta da rede |
| `bind-address = 0.0.0.0` | aceita ligações de outros contentores |

## init.sh

| Parte | Comentário |
|---|---|
| `#!/bin/bash` | corre com o bash |
| `set -e` | se algo falhar, pára |
| `DB_PASSWORD=$(cat /run/secrets/db_password)` | lê a password do *secret* (a do root é igual) |
| `mkdir -p /run/mysqld` e `chown` | cria a pasta do *socket* e entrega-a ao utilizador `mysql` |
| `if [ ! -d ... ]; then ... fi` | só se a pasta da base de dados não existir: `mariadb-install-db` |
| `mariadbd --bootstrap <<EOF ... EOF` | o servidor lê o SQL, executa e sai, sem rede |
| `exec mariadbd --user=mysql` | a MariaDB toma o lugar do script (PID 1) |

## O SQL, em português

| SQL | Em português |
|---|---|
| `USE mysql; FLUSH PRIVILEGES;` | abre o registo interno e carrega as permissões |
| `CREATE DATABASE IF NOT EXISTS` | cria a base de dados, se ainda não existir |
| `CREATE USER IF NOT EXISTS ... '%'` | cria o utilizador, se ainda não existir |
| `ALTER USER ...` | acerta a password com o *secret* |
| `GRANT ALL PRIVILEGES ON base.*` | dá-lhe tudo, só nessa base de dados |
| `ALTER USER 'root'@'localhost'` | põe password no root |
| `FLUSH PRIVILEGES;` | aplica as alterações |

**`'%'` e `'localhost'`:** `localhost` quer dizer "de dentro deste contentor". `%` quer dizer "de qualquer lado". O WordPress está noutro contentor, por isso o utilizador dele precisa de `%`. O root fica só em `localhost`.

## Para provar ao avaliador

```bash
docker exec mariadb ps aux
```

```bash
docker exec -it mariadb mariadb -u root -p
```

Lá dentro: `SHOW DATABASES;`, `USE wordpress;`, `SHOW TABLES;`.
