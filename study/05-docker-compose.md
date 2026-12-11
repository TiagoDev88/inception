# 05 — docker-compose.yml, .env e secrets

## O que é

O `docker-compose.yml` descreve a infraestrutura inteira num só ficheiro: os 3 serviços,
a rede, os volumes e os secrets. Com um comando (`docker compose up`) tudo é construído
e arrancado na ordem certa. O subject obriga a usar docker compose.

---

## 1. `srcs/docker-compose.yml`

```yaml
services:

  mariadb:
    build: requirements/mariadb
    image: mariadb:inception
    container_name: mariadb
    env_file: .env
    secrets:
      - db_password
      - db_root_password
    volumes:
      - mariadb:/var/lib/mysql
    networks:
      - inception
    restart: unless-stopped
    healthcheck:
      test: ["CMD", "mariadb-admin", "ping", "-h", "localhost"]
      interval: 5s
      timeout: 3s
      retries: 10

  wordpress:
    build: requirements/wordpress
    image: wordpress:inception
    container_name: wordpress
    env_file: .env
    secrets:
      - db_password
      - credentials
    volumes:
      - wordpress:/var/www/html
    networks:
      - inception
    depends_on:
      mariadb:
        condition: service_healthy
    restart: unless-stopped

  nginx:
    build:
      context: requirements/nginx
      args:
        DOMAIN_NAME: ${DOMAIN_NAME}
    image: nginx:inception
    container_name: nginx
    ports:
      - "443:443"
    volumes:
      - wordpress:/var/www/html
    networks:
      - inception
    depends_on:
      - wordpress
    restart: unless-stopped

volumes:
  mariadb:
    driver: local
    driver_opts:
      type: none
      o: bind
      device: /home/tfilipe-/data/mariadb
  wordpress:
    driver: local
    driver_opts:
      type: none
      o: bind
      device: /home/tfilipe-/data/wordpress

networks:
  inception:
    driver: bridge

secrets:
  db_password:
    file: ../secrets/db_password.txt
  db_root_password:
    file: ../secrets/db_root_password.txt
  credentials:
    file: ../secrets/credentials.txt
```

Os caminhos (`requirements/...`, `../secrets/...`) são **relativos à pasta do
docker-compose.yml** (`srcs/`).

### Cada chave, explicada

| Chave | Porquê |
|---|---|
| `build:` | Pasta com o Dockerfile. **Constrói** a imagem em vez de a descarregar |
| `image: mariadb:inception` | Nome da imagem = **nome do serviço** (regra do subject). A tag `:inception` evita a tag `latest` (proibida) e evita confundir com as imagens oficiais do Docker Hub |
| `container_name:` | Nome fixo do container (mais fácil para `docker logs mariadb`) |
| `env_file: .env` | Carrega as variáveis do `.env` dentro do container |
| `secrets:` | Que secrets este serviço recebe. Aparecem em `/run/secrets/<nome>` |
| `volumes: - mariadb:/var/lib/mysql` | Liga o volume `mariadb` à pasta de dados dentro do container |
| `networks: - inception` | Liga o container à rede `inception`. **A linha `networks` é obrigatória** no subject |
| `restart: unless-stopped` | Se o container crashar, o Docker reinicia-o (regra do subject). Só não reinicia se o parares tu |
| `healthcheck:` | O Docker testa de 5 em 5 s se o MariaDB responde (`mariadb-admin ping`) |
| `depends_on: condition: service_healthy` | O WordPress só arranca quando o MariaDB estiver **pronto** (healthy), não só "arrancado". É isto que evita um loop de espera no `setup.sh` |
| `depends_on: - wordpress` | O NGINX arranca depois do WordPress |
| `build: args: DOMAIN_NAME` | Passa o domínio ao `ARG` do Dockerfile do NGINX (para o certificado) |
| `${DOMAIN_NAME}` | O compose lê o `.env` da pasta `srcs/` e substitui o valor |
| `ports: - "443:443"` | **Só o NGINX** publica uma porta: 443 da VM → 443 do container |

O MariaDB e o WordPress **não** têm `ports:`. Só são acessíveis dentro da rede `inception`.

### Volumes: named volumes com os dados em `/home/tfilipe-/data`

O subject pede duas coisas que parecem contraditórias:
- *"You must use Docker **named volumes**... Bind mounts are not allowed"*
- *"...their data ends up in `/home/login/data` on the host machine"*

A solução é um **named volume** (gerido pelo Docker, aparece em `docker volume ls`) com
`driver_opts` que dizem onde guardar os dados:

| | Bind mount (proibido) | Named volume (o nosso) |
|---|---|---|
| Como se escreve no serviço | `- /home/tfilipe-/data/mariadb:/var/lib/mysql` | `- mariadb:/var/lib/mysql` |
| Declarado em `volumes:` no fim | Não | Sim |
| Aparece em `docker volume ls` | Não | Sim |
| Gerido pelo Docker | Não | Sim |

- `type: none` + `o: bind`: o driver `local` guarda os dados numa pasta do host em vez da
  pasta interna do Docker (`/var/lib/docker/volumes`).
- `device:`: essa pasta. **Tem de existir antes** do `docker compose up` (o Makefile cria-a).

### Rede

- `driver: bridge`: rede privada virtual só para estes containers.
- Os containers encontram-se **pelo nome do serviço** (`mariadb`, `wordpress`): o Docker tem
  um DNS interno.
- Proibido: `network: host` (o container usava a rede da VM diretamente, sem isolamento),
  `links:` e `--link` (forma antiga e obsoleta de ligar containers).

### Secrets

- Cada secret é um ficheiro em `secrets/` (fora do git).
- O Docker monta-o dentro do container em `/run/secrets/<nome>`, só nos serviços que o pedem
  (o NGINX não recebe nenhum).
- As passwords **não** aparecem no `docker inspect` nem nas variáveis de ambiente.

---

## 2. `srcs/.env`

```bash
DOMAIN_NAME=tfilipe-.42.fr

# MariaDB
MYSQL_DATABASE=wordpress
MYSQL_USER=wpuser

# WordPress
WP_TITLE=Inception
WP_ADMIN_USER=tfilipe
WP_ADMIN_EMAIL=tfilipe@student.42porto.com
WP_USER=writer
WP_USER_EMAIL=writer@student.42porto.com
```

- Só configuração **não sensível**. Nenhuma password aqui.
- ⚠️ `WP_ADMIN_USER` **não** pode conter `admin`/`Admin`/`administrator`.
- Este ficheiro está no `.gitignore`. O `srcs/.env.example` (no git) mostra o formato.

## 3. `secrets/`

| Ficheiro | Conteúdo (exemplo de formato) | Usado por |
|---|---|---|
| `db_root_password.txt` | `uma_password` (uma linha) | mariadb |
| `db_password.txt` | `outra_password` (uma linha) | mariadb, wordpress |
| `credentials.txt` | `WP_ADMIN_PASSWORD=...` e `WP_USER_PASSWORD=...` (2 linhas) | wordpress |

Para criar a partir dos exemplos:
```bash
cp srcs/.env.example srcs/.env
for f in secrets/*.example; do cp "$f" "${f%.example}"; done
```
e depois edita os valores.

### Secrets vs variáveis de ambiente

| | Variáveis de ambiente (`.env`) | Docker secrets |
|---|---|---|
| Onde ficam no container | No ambiente do processo | Num ficheiro em `/run/secrets/` |
| Visíveis em `docker inspect` | **Sim** | Não |
| Herdadas por processos filhos / logs | Podem aparecer | Não |
| Bom para | Nomes, domínio, configuração | Passwords, chaves |

---

## Testar a infraestrutura completa

Na VM, na raiz do projeto (com `.env` e `secrets/` preenchidos):

```bash
mkdir -p /home/tfilipe-/data/mariadb /home/tfilipe-/data/wordpress
docker compose -f srcs/docker-compose.yml up -d --build
docker compose -f srcs/docker-compose.yml ps     # os 3 "Up", mariadb "(healthy)"
docker logs wordpress                            # deve acabar com "Created user 2."
```

Depois abre `https://tfilipe-.42.fr` no Firefox da VM (aceita o aviso do certificado).
Os testes da avaliação estão em `08-testes-avaliacao.md`.

Para parar: `docker compose -f srcs/docker-compose.yml down`
(a seguir, o Makefile faz isto por ti).

## Perguntas para te testares

1. Porque é que só o NGINX tem `ports:`?
2. Qual a diferença entre um named volume e um bind mount? O teu é qual? Como provas?
3. Para que servem o `healthcheck` e o `condition: service_healthy`?
4. O que acontece aos dados depois de `docker compose down`? E depois de `down -v`?
5. Como é que o container `wordpress` encontra o `mariadb`?
6. Porque é que `network: host` é proibido?
7. Secrets vs variáveis de ambiente: porque é que as passwords estão nos secrets?
8. Porque é que as imagens têm a tag `:inception`?
