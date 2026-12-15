# 03 — Container WordPress + PHP-FPM

## O que é

- **WordPress**: o site (escrito em PHP). Guarda os ficheiros em `/var/www/html` e os dados
  (posts, utilizadores...) no MariaDB.
- **PHP-FPM** (*FastCGI Process Manager*): o programa que **executa PHP**. Não é um servidor
  web: não fala HTTP nem HTTPS. Recebe pedidos do NGINX pelo protocolo **FastCGI**, na
  porta **9000**, executa o PHP e devolve o resultado.
- **wp-cli**: ferramenta de linha de comandos para instalar e configurar o WordPress sem
  abrir o browser. É o que permite automatizar a instalação no script.

```
NGINX ──FastCGI (9000)──► PHP-FPM executa o PHP do WordPress ──SQL (3306)──► MariaDB
```

O subject pede: *"WordPress + php-fpm (it must be installed and configured) only, without
nginx"*. Por isso este container **não** tem nginx.

## Ficheiros a escrever

```
srcs/requirements/wordpress/
├── Dockerfile
├── .dockerignore
├── conf/www.conf       ← configuração do PHP-FPM
└── tools/setup.sh      ← script de arranque (instala o WordPress na 1.ª vez)
```

Escreve-os à mão. No ficheiro real, escreve os comentários **em inglês**
(ou pede-me para os pôr, como no `init.sh` do MariaDB).

---

### 1. `conf/www.conf`

```ini
[www]
user = www-data
group = www-data

listen = 9000

pm = dynamic
pm.max_children = 5
pm.start_servers = 2
pm.min_spare_servers = 1
pm.max_spare_servers = 3
```

| Linha | Porquê |
|---|---|
| `[www]` | Nome do *pool* (grupo de processos PHP) |
| `user/group = www-data` | Os processos PHP correm como `www-data`, não como root |
| `listen = 9000` | **Importante.** Por defeito o PHP-FPM escuta num *socket* de ficheiro (só visível dentro do container). Com `9000` escuta na rede, e o NGINX (outro container) consegue ligar-se |
| `pm = dynamic` | O número de processos PHP sobe e desce conforme os pedidos |
| `pm.max_children` | Máximo de processos PHP ao mesmo tempo |
| `pm.start_servers` | Processos criados ao arrancar |
| `pm.min/max_spare_servers` | Mínimo/máximo de processos parados à espera de pedidos |

Este ficheiro **substitui** o `www.conf` original do Debian.

---

### 2. `tools/setup.sh`

```bash
#!/bin/bash
# -----------------------------------------------------------------------------
# Script de arranque do WordPress
#
# No primeiro arranque (volume vazio):
#   1. descarrega o WordPress,
#   2. cria o wp-config.php (ligação à base de dados),
#   3. instala o WordPress e cria o administrador,
#   4. cria um segundo utilizador (não administrador).
# Em todos os arranques, corre depois o PHP-FPM em foreground como PID 1.
#
# As passwords vêm dos Docker secrets (/run/secrets/...).
# Tudo o resto vem das variáveis de ambiente (.env).
# -----------------------------------------------------------------------------

# Pára o script se algum comando falhar
set -e

# Lê as passwords dos Docker secrets
DB_PASSWORD=$(cat /run/secrets/db_password)
WP_ADMIN_PASSWORD=$(grep '^WP_ADMIN_PASSWORD=' /run/secrets/credentials | cut -d= -f2-)
WP_USER_PASSWORD=$(grep '^WP_USER_PASSWORD=' /run/secrets/credentials | cut -d= -f2-)

# O PHP-FPM precisa desta pasta para o ficheiro de PID; não existe por defeito
mkdir -p /run/php

# Só no primeiro arranque: se o wp-config.php não existe, o WordPress não está instalado.
# Nos arranques seguintes os ficheiros já estão no volume e isto é saltado.
if [ ! -f /var/www/html/wp-config.php ]; then

    # Descarrega os ficheiros do WordPress para /var/www/html
    wp core download --allow-root

    # Cria o wp-config.php; o host da base de dados é o nome do serviço MariaDB
    wp config create --allow-root --skip-check \
        --dbname="${MYSQL_DATABASE}" \
        --dbuser="${MYSQL_USER}" \
        --dbpass="${DB_PASSWORD}" \
        --dbhost="mariadb:3306"

    # Cria as tabelas do WordPress e a conta de administrador
    wp core install --allow-root --skip-email \
        --url="https://${DOMAIN_NAME}" \
        --title="${WP_TITLE}" \
        --admin_user="${WP_ADMIN_USER}" \
        --admin_password="${WP_ADMIN_PASSWORD}" \
        --admin_email="${WP_ADMIN_EMAIL}"

    # Cria o segundo utilizador (não administrador)
    wp user create --allow-root \
        "${WP_USER}" "${WP_USER_EMAIL}" \
        --role=author \
        --user_pass="${WP_USER_PASSWORD}"
fi

# O PHP-FPM corre como www-data, por isso tem de ser dono dos ficheiros do site
chown -R www-data:www-data /var/www/html

# Substitui este script pelo PHP-FPM em foreground (-F): fica PID 1
exec php-fpm8.2 -F
```

**O que tens de saber explicar:**

- **Ler o `credentials`**: o ficheiro tem uma linha por password (`WP_ADMIN_PASSWORD=...`).
  - `grep '^WP_ADMIN_PASSWORD='` apanha só essa linha (`^` = início da linha).
  - `cut -d= -f2-` corta pelo `=` e fica com tudo a partir do 2.º campo, ou seja, o valor
    (o `-` no fim mantém o valor inteiro mesmo que a password tenha `=`).
- **"Só no primeiro arranque"**: o sinal é o `wp-config.php`. Se existe, o WordPress já foi
  instalado e os ficheiros estão no volume.
- **`--allow-root`**: o script corre como root dentro do container, e o wp-cli recusa
  correr como root sem esta opção (por segurança).
- **`--dbhost="mariadb:3306"`**: `mariadb` é o **nome do serviço** no docker-compose. A rede
  Docker tem um DNS interno que traduz esse nome para o IP do container.
- **`--skip-check`**: não testa a ligação à base de dados ao criar o `wp-config.php`.
- **`--skip-email`**: não tenta enviar email de boas-vindas (não há servidor de email).
- **`--url="https://${DOMAIN_NAME}"`**: o endereço do site. Tem de ser o teu domínio com `https`.
- **Dois utilizadores** (regra do subject): o administrador e um `author`.
  - ⚠️ O nome do **administrador** não pode conter `admin`, `Admin` nem `administrator`
    (ex.: `admin`, `admin42`, `Administrator` são proibidos). Usa, por exemplo, o teu login.
- **E se o MariaDB ainda não estiver pronto?** O `wp core install` precisa da base de dados.
  Isto resolve-se no docker-compose com um `healthcheck` no MariaDB e
  `depends_on: condition: service_healthy` no WordPress (ver `05-docker-compose.md`).
  Assim **não precisas de nenhum loop de espera** no script.
- **`chown -R www-data:www-data`**: o wp-cli corre como root, por isso os ficheiros ficam do
  root; o PHP-FPM corre como `www-data` e precisa de os poder ler e escrever (uploads...).
- **`exec php-fpm8.2 -F`**: `-F` = *foreground* (sem isto, o PHP-FPM ia para fundo como
  daemon, o script acabava e o container morria). O `exec` deixa-o como PID 1.

---

### 3. `Dockerfile`

```dockerfile
FROM debian:bookworm

RUN apt-get update && \
    apt-get install -y --no-install-recommends \
        php8.2-fpm php8.2-mysql php8.2-cli php8.2-curl php8.2-mbstring php8.2-xml php8.2-zip \
        curl ca-certificates && \
    rm -rf /var/lib/apt/lists/*

RUN curl -o /usr/local/bin/wp https://raw.githubusercontent.com/wp-cli/builds/gh-pages/phar/wp-cli.phar && \
    chmod +x /usr/local/bin/wp

COPY conf/www.conf /etc/php/8.2/fpm/pool.d/www.conf
COPY tools/setup.sh /usr/local/bin/setup.sh
RUN chmod +x /usr/local/bin/setup.sh

WORKDIR /var/www/html

EXPOSE 9000

ENTRYPOINT ["/usr/local/bin/setup.sh"]
```

| Pacote / linha | Porquê |
|---|---|
| `php8.2-fpm` | O PHP-FPM (o Debian 12 traz o PHP 8.2) |
| `php8.2-mysql` | Permite ao PHP falar com o MariaDB |
| `php8.2-cli` | PHP de linha de comandos: o wp-cli precisa dele |
| `php8.2-zip` | **Obrigatório**: o wp-cli precisa dele para descompactar o WordPress |
| `php8.2-curl`, `mbstring`, `xml` | Extensões que o WordPress recomenda |
| `curl`, `ca-certificates` | Para descarregar o wp-cli por HTTPS |
| `RUN curl -o /usr/local/bin/wp ...` | Instala o wp-cli como comando `wp` |
| `COPY conf/www.conf ...` | Substitui a configuração do pool do PHP-FPM |
| `WORKDIR /var/www/html` | Pasta onde os comandos `wp` correm (e onde fica o site) |
| `EXPOSE 9000` | Documenta a porta do PHP-FPM (só a rede interna a usa) |

Descarregar o **wp-cli** e o **WordPress** não é o mesmo que usar uma imagem pronta: a imagem
é construída por ti a partir de `debian:bookworm`. O que o subject proíbe são imagens
prontas do Docker Hub (ex.: `FROM wordpress`).

### 4. `.dockerignore`

```
.git
*.md
```

---

## Testar

O WordPress precisa do MariaDB, por isso o teste completo é feito com o docker-compose
(`05-docker-compose.md`). Para já, confirma só que a imagem constrói sem erros:

```bash
docker build -t wordpress srcs/requirements/wordpress
docker rmi wordpress
```

## Perguntas para te testares

1. Qual a diferença entre o PHP-FPM e o NGINX? Porque é que precisamos dos dois?
2. Porque é que o `www.conf` tem `listen = 9000` em vez do socket por defeito?
3. Como é que o WordPress sabe onde está o MariaDB? O que é `mariadb` em `mariadb:3306`?
4. O que acontece ao `setup.sh` no segundo arranque? Porquê?
5. Porque é que é preciso `--allow-root`?
6. Porque é que o administrador não se pode chamar `admin`?
7. Para que serve o `-F` no `php-fpm8.2 -F`?
8. Como é que o script espera pelo MariaDB sem usar um loop?

## De onde veio o `setup.sh` (fontes)

O script não foi copiado de uma página. Foi escrito com ajuda de IA, juntando peças que estão
documentadas. Abre cada link antes da defesa: no README só cito o que consultei.

| No script | Fonte |
|---|---|
| `wp core download` | https://developer.wordpress.org/cli/commands/core/download/ |
| `wp config create`, `--skip-check` | https://developer.wordpress.org/cli/commands/config/create/ |
| `wp core install`, `--skip-email` | https://developer.wordpress.org/cli/commands/core/install/ |
| `wp user create`, `--user_pass` | https://developer.wordpress.org/cli/commands/user/create/ |
| `php-fpm8.2 -F` | https://manpages.debian.org/bookworm/php8.2-fpm/php-fpm8.2.8.en.html |
| `www.conf` (`listen`, `pm.max_children`...) | https://www.php.net/manual/en/install.fpm.configuration.php |
| `/run/secrets/...` | https://docs.docker.com/compose/how-tos/use-secrets/ |
| `ENTRYPOINT`, PID 1 | https://docs.docker.com/reference/dockerfile/ |
| `grep`, `cut`, `set -e`, `exec` | no terminal: `man grep`, `man cut`, `help set`, `help exec` |

**Script completo para comparar** (imagem oficial do WordPress, maior e diferente do meu, mas também
prepara o WordPress no arranque e acaba com um `exec`):
https://github.com/docker-library/wordpress/blob/master/docker-entrypoint.sh

**Para a defesa:** "O script foi feito com ajuda de IA, a partir da documentação do wp-cli e do
Docker. Cada comando está nestas páginas e sei explicar o que faz."
