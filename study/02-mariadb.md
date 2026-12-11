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
set -e

# Ler as passwords dos Docker secrets
DB_PASSWORD=$(cat /run/secrets/db_password)
DB_ROOT_PASSWORD=$(cat /run/secrets/db_root_password)

# Pasta do socket (não existe por defeito no container)
mkdir -p /run/mysqld
chown mysql:mysql /run/mysqld

# Se o volume estiver vazio, criar as tabelas de sistema do MariaDB
if [ ! -d /var/lib/mysql/mysql ]; then
    mariadb-install-db --user=mysql --datadir=/var/lib/mysql
fi

# Configurar só na primeira vez (se a base de dados ainda não existe)
if [ ! -d "/var/lib/mysql/${MYSQL_DATABASE}" ]; then
    # Arrancar um servidor temporário, sem rede, só para configurar
    mariadbd --user=mysql --skip-networking &
    pid=$!

    # Esperar (no máximo 30 s) até o servidor estar pronto
    for i in $(seq 1 30); do
        mariadb-admin ping --silent && break
        sleep 1
    done

    mariadb -u root <<EOF
CREATE DATABASE IF NOT EXISTS \`${MYSQL_DATABASE}\`;
CREATE USER IF NOT EXISTS '${MYSQL_USER}'@'%' IDENTIFIED BY '${DB_PASSWORD}';
GRANT ALL PRIVILEGES ON \`${MYSQL_DATABASE}\`.* TO '${MYSQL_USER}'@'%';
ALTER USER 'root'@'localhost' IDENTIFIED BY '${DB_ROOT_PASSWORD}';
FLUSH PRIVILEGES;
EOF

    # Desligar o servidor temporário
    mariadb-admin -u root -p"${DB_ROOT_PASSWORD}" shutdown
    wait $pid
fi

# Passar o PID 1 ao MariaDB, em foreground
exec mariadbd --user=mysql
```

**O que tens de saber explicar:**

- `#!/bin/bash`: diz que o script corre com bash.
- `set -e`: se algum comando falhar, o script pára (em vez de continuar com erros).
- **Passwords** vêm de `/run/secrets/` (Docker secrets). **Nome da base de dados e do
  utilizador** vêm de variáveis de ambiente (`.env`): `MYSQL_DATABASE`, `MYSQL_USER`.
- `mariadb-install-db`: cria as tabelas internas do MariaDB quando o volume está vazio.
- **"Só na primeira vez"**: se `/var/lib/mysql/<base_de_dados>` já existe, o volume já tem
  dados e não é preciso configurar outra vez. É isto que faz os dados persistirem.
- **Servidor temporário com `--skip-networking`**: para configurar sem ninguém de fora se
  ligar a meio. O `&` corre-o em fundo e `$!` guarda o seu PID.
- **Loop `for` de 30 s**: espera **limitada** até o servidor responder, só durante a
  configuração. Não é o loop infinito proibido (esse mantinha o container vivo para sempre).
- **O SQL:**
  - `CREATE DATABASE`: cria a base de dados do WordPress.
  - `CREATE USER '...'@'%'`: o `%` quer dizer "de qualquer máquina" → o container do
    WordPress pode ligar-se.
  - `GRANT ALL PRIVILEGES ON base.*`: o utilizador só tem acesso a **esta** base de dados.
  - `ALTER USER 'root'@'localhost'`: põe password no root (por defeito não tem).
  - `FLUSH PRIVILEGES`: aplica as alterações de permissões.
  - As `` \` `` são backticks escapados (protegem o nome da base de dados no SQL).
- `<<EOF ... EOF`: *heredoc*, envia aquele texto como input para o comando `mariadb`.
- `wait $pid`: espera que o servidor temporário termine mesmo.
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
3. Porque é que o servidor temporário usa `--skip-networking`?
4. Qual a diferença entre `'wpuser'@'%'` e `'wpuser'@'localhost'`?
5. O que faz o `exec` na última linha? O que aconteceria sem ele?
6. Onde estão as passwords e porque não estão no Dockerfile nem no `.env`?
7. O `EXPOSE 3306` torna o MariaDB acessível a partir do browser? Porquê?
