# 02 — Container MariaDB

## O que é

O MariaDB é o servidor de base de dados (compatível com MySQL). O WordPress guarda lá
posts, utilizadores, comentários e configurações.

## Ficheiros a escrever

```
srcs/requirements/mariadb/
├── Dockerfile            ← como construir a imagem
├── .dockerignore
├── conf/50-server.cnf    ← configuração do servidor
└── tools/init.sh         ← script de arranque (cria base de dados e utilizadores)
```

Escreve-os **à mão**, a perceber cada linha. Depois apaga os `.gitkeep` de `conf/` e `tools/`.

---

### 1. `conf/50-server.cnf`

```ini
[mysqld]
user         = mysql
datadir      = /var/lib/mysql
socket       = /run/mysqld/mysqld.sock
port         = 3306
bind-address = 0.0.0.0
```

| Linha | Porquê |
|---|---|
| `[mysqld]` | Secção com as opções do servidor |
| `user = mysql` | O servidor corre como utilizador `mysql`, não como root |
| `datadir` | Onde ficam os dados. **É esta pasta que vai ligar ao volume** |
| `socket` | Ficheiro para ligações locais (dentro do próprio container) |
| `port = 3306` | Porta padrão do MariaDB/MySQL |
| `bind-address = 0.0.0.0` | Por defeito só aceita ligações de `127.0.0.1` (ele próprio). Com `0.0.0.0` aceita de outros containers, e o WordPress precisa disso |

---

### 2. `tools/init.sh`

```bash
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
```

Os comentários estão em inglês (como o resto do código). Dentro do SQL, os comentários
usam `--` em vez de `#`, porque é a sintaxe de comentário do SQL.

**O que tens de saber explicar:**

- `#!/bin/bash`: diz que o script corre com bash.
- `set -e`: se algum comando falhar, o script pára (em vez de continuar com erros).
- **Passwords** vêm de `/run/secrets/` (Docker secrets). **Nome da base de dados e do
  utilizador** vêm de variáveis de ambiente (`.env`): `MYSQL_DATABASE`, `MYSQL_USER`.
- **"Só na primeira vez"**: se `/var/lib/mysql/<base_de_dados>` já existe, o volume já tem
  dados e não é preciso configurar outra vez. É isto que faz os dados persistirem.
- `mariadb-install-db`: cria as tabelas internas do MariaDB (utilizadores, permissões...).
- **`mariadbd --bootstrap`**: arranca o servidor num modo especial que lê comandos SQL do
  input, executa-os e termina. Não abre rede e não é preciso esperar por ele.
  - `FLUSH PRIVILEGES` no início: neste modo as tabelas de permissões não vêm carregadas;
    sem isto, `CREATE USER` e `ALTER USER` falham.
- **O SQL:**
  - `CREATE DATABASE`: cria a base de dados do WordPress.
  - `CREATE USER '...'@'%'`: o `%` quer dizer "de qualquer máquina" → o container do
    WordPress pode ligar-se.
  - `GRANT ALL PRIVILEGES ON base.*`: o utilizador só tem acesso a **esta** base de dados.
  - `ALTER USER 'root'@'localhost'`: põe password no root (por defeito não tem).
  - `FLUSH PRIVILEGES`: aplica as alterações de permissões.
  - As `` \` `` são backticks escapados (protegem o nome da base de dados no SQL).
- `<<EOF ... EOF`: *heredoc*, envia aquele texto como input para o comando `mariadb`.
- **`exec mariadbd`**: o MariaDB substitui o script e fica como **PID 1**, em foreground.

---

### 3. `Dockerfile`

```dockerfile
FROM debian:bookworm

RUN apt-get update && \
    apt-get install -y --no-install-recommends mariadb-server && \
    rm -rf /var/lib/apt/lists/*

COPY conf/50-server.cnf /etc/mysql/mariadb.conf.d/50-server.cnf
COPY tools/init.sh /usr/local/bin/init.sh
RUN chmod +x /usr/local/bin/init.sh

EXPOSE 3306

ENTRYPOINT ["/usr/local/bin/init.sh"]
```

| Linha | Porquê |
|---|---|
| `FROM debian:bookworm` | Penúltima versão estável do Debian (regra do subject) |
| `--no-install-recommends` | Instala só o necessário |
| `rm -rf /var/lib/apt/lists/*` | Imagem mais pequena |
| `COPY conf/...` | Substitui a configuração por defeito do Debian pela tua |
| `chmod +x` | Dá permissão de execução ao script |
| `EXPOSE 3306` | Documenta a porta. **Não** a abre para fora |
| `ENTRYPOINT` | Corre o `init.sh` quando o container arranca |

**Nenhuma password no Dockerfile** (regra do subject).

---

### 4. `.dockerignore`

```
.git
*.md
```

---

## Testar sozinho (antes do docker-compose)

Na pasta `~/inception` da VM:

**1. Passwords de teste nos secrets** (estes `.txt` são ignorados pelo git):
```bash
echo "escolhe_uma_password_root" > secrets/db_root_password.txt
echo "escolhe_uma_password_wp"   > secrets/db_password.txt
```

**2. Construir e correr:**
```bash
docker build -t mariadb srcs/requirements/mariadb

docker run -d --name mariadb \
  -e MYSQL_DATABASE=wordpress -e MYSQL_USER=wpuser \
  -v $PWD/secrets/db_password.txt:/run/secrets/db_password:ro \
  -v $PWD/secrets/db_root_password.txt:/run/secrets/db_root_password:ro \
  mariadb
```
Os `-v` aqui só simulam os secrets para o teste. No projeto é o docker-compose que o faz.

**3. Verificar:**
```bash
docker ps                      # o container deve estar "Up"
docker logs mariadb            # não deve haver erros
docker exec -it mariadb mariadb -u wpuser -p -e "SHOW DATABASES;"
#   (pede a password: a do db_password.txt) → deve aparecer "wordpress"
docker exec mariadb ps aux     # o mariadbd deve ter PID 1
```

**4. Limpar:**
```bash
docker rm -f mariadb
```

**5. Commit:**
```bash
git add srcs/requirements/mariadb
git commit -m "Add MariaDB container"
git push
```

## Perguntas para te testares

1. Porque é que o `bind-address` tem de ser `0.0.0.0`?
2. O que acontece ao `init.sh` na **segunda** vez que o container arranca? Porquê?
3. O que faz o modo `--bootstrap` e porque é preciso o `FLUSH PRIVILEGES` no início?
4. Qual a diferença entre `'wpuser'@'%'` e `'wpuser'@'localhost'`?
5. O que faz o `exec` na última linha? O que aconteceria sem ele?
6. Onde estão as passwords e porque não estão no Dockerfile nem no `.env`?
7. O `EXPOSE 3306` torna o MariaDB acessível a partir do browser? Porquê?
