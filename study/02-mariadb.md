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
# Script de arranque do MariaDB
#
# No primeiro arranque (volume vazio):
#   1. cria as tabelas de sistema do MariaDB,
#   2. cria a base de dados do WordPress e o seu utilizador,
#   3. define a password do root.
# Em todos os arranques, corre depois o servidor em foreground como PID 1.
#
# As passwords vêm dos Docker secrets (/run/secrets/...).
# Os nomes da base de dados e do utilizador vêm do .env:
#   MYSQL_DATABASE, MYSQL_USER
# -----------------------------------------------------------------------------

# Pára o script se algum comando falhar
set -e

# Lê as passwords dos Docker secrets
DB_PASSWORD=$(cat /run/secrets/db_password)
DB_ROOT_PASSWORD=$(cat /run/secrets/db_root_password)

# O servidor precisa desta pasta para o socket; não existe por defeito
mkdir -p /run/mysqld
chown mysql:mysql /run/mysqld

# Só no primeiro arranque: se a pasta da base de dados ainda não existe,
# o volume é novo e é preciso inicializar.
# Nos arranques seguintes os dados já estão no volume e isto é saltado.
if [ ! -d "/var/lib/mysql/${MYSQL_DATABASE}" ]; then

    # Cria as tabelas de sistema do MariaDB na pasta de dados
    mariadb-install-db --user=mysql --datadir=/var/lib/mysql

    # Corre o SQL abaixo em modo bootstrap: o servidor lê os comandos,
    # executa-os e termina (sem rede, sem ser preciso esperar)
    mariadbd --user=mysql --bootstrap <<EOF
-- Carrega as tabelas de permissões (não vêm carregadas no modo bootstrap)
USE mysql;
FLUSH PRIVILEGES;

-- Base de dados usada pelo WordPress
CREATE DATABASE IF NOT EXISTS \`${MYSQL_DATABASE}\`;

-- Utilizador do WordPress; '%' permite ligações de outros containers
CREATE USER IF NOT EXISTS '${MYSQL_USER}'@'%' IDENTIFIED BY '${DB_PASSWORD}';

-- Este utilizador só tem acesso à base de dados do WordPress
GRANT ALL PRIVILEGES ON \`${MYSQL_DATABASE}\`.* TO '${MYSQL_USER}'@'%';

-- Define a password do root
ALTER USER 'root'@'localhost' IDENTIFIED BY '${DB_ROOT_PASSWORD}';

-- Aplica as alterações de permissões
FLUSH PRIVILEGES;
EOF
fi

# Substitui este script pelo servidor MariaDB: o servidor fica PID 1, em
# foreground (o container vive enquanto ele estiver a correr)
exec mariadbd --user=mysql
```

Aqui os comentários estão em português para estudares. O ficheiro real
`srcs/requirements/mariadb/tools/init.sh` tem os mesmos comentários **em inglês**.
Dentro do SQL, os comentários usam `--` em vez de `#`, porque é a sintaxe de comentário do SQL.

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

## De onde veio o `init.sh` (fontes)

O script não foi copiado de uma página. Foi escrito com ajuda de IA, juntando peças que estão
documentadas. Abre cada link antes da defesa: no README só cito o que consultei.

A versão atual do `init.sh` está explicada em [aulas/MARIADB.md](../aulas/MARIADB.md).

| No script | Fonte |
|---|---|
| `mariadb-install-db --user --datadir` | https://mariadb.com/docs/server/clients-and-utilities/deployment-tools/mariadb-install-db |
| `mariadbd --bootstrap`, `--user` | https://mariadb.com/docs/server/server-management/starting-and-stopping-mariadb/mariadbd-options |
| `CREATE DATABASE IF NOT EXISTS` | https://mariadb.com/docs/server/reference/sql-statements/data-definition/create/create-database |
| `CREATE USER ... '%' IDENTIFIED BY` | https://mariadb.com/docs/server/reference/sql-statements/account-management-sql-statements/create-user |
| `ALTER USER` | https://mariadb.com/docs/server/reference/sql-statements/account-management-sql-statements/alter-user |
| `GRANT ALL PRIVILEGES` | https://mariadb.com/docs/server/reference/sql-statements/account-management-sql-statements/grant |
| `FLUSH PRIVILEGES` | https://mariadb.com/docs/server/reference/sql-statements/administrative-sql-statements/flush-commands/flush |
| `bind-address` (no `50-server.cnf`) | https://mariadb.com/docs/server/mariadb-quickstart-guides/mariadb-remote-connection-guide |
| `/run/secrets/...` | https://docs.docker.com/compose/how-tos/use-secrets/ |
| `ENTRYPOINT`, PID 1 | https://docs.docker.com/reference/dockerfile/ |
| `set -e`, `exec` | no terminal: `help set` e `help exec` |

**Script completo para comparar** (imagem oficial da MariaDB, muito maior que o meu, mas também usa
`mariadb-install-db` e `CREATE USER` e acaba com um `exec`):
https://github.com/MariaDB/mariadb-docker/blob/master/docker-entrypoint.sh

**Para a defesa:** "O script foi feito com ajuda de IA, a partir da documentação da MariaDB e do
Docker. Cada comando está nestas páginas e sei explicar o que faz."
