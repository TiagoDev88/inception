# 04 — Container NGINX + TLS

## O que é

- **NGINX**: o servidor web. É a **única porta de entrada** da infraestrutura (porta 443).
  - Ficheiros estáticos (imagens, CSS, JS) → serve-os diretamente do volume do WordPress.
  - Ficheiros `.php` → envia-os ao PHP-FPM (`wordpress:9000`) e devolve a resposta.
- **TLS** (o "S" do HTTPS): cifra a ligação entre o browser e o servidor.
  - O subject só permite **TLSv1.2 ou TLSv1.3** (as versões antigas são inseguras).
  - Precisa de um **certificado**. Como `tfilipe-.42.fr` não é um domínio real, usamos um
    certificado **auto-assinado** (criado por nós com o `openssl`). Por isso o browser
    mostra um aviso: é normal, aceita-se o risco.

## Ficheiros a escrever

```
srcs/requirements/nginx/
├── Dockerfile
├── .dockerignore
└── conf/nginx.conf
```

(A pasta `tools/` não é precisa aqui: o NGINX não precisa de script de arranque.
Podes deixá-la com o `.gitkeep`, para manter a estrutura do subject.)

---

### 1. `conf/nginx.conf`

```nginx
server {
    # Só HTTPS, na porta 443
    listen 443 ssl;
    listen [::]:443 ssl;

    server_name tfilipe-.42.fr;

    # Certificado TLS criado no Dockerfile
    ssl_certificate     /etc/nginx/ssl/inception.crt;
    ssl_certificate_key /etc/nginx/ssl/inception.key;

    # Só TLSv1.2 e TLSv1.3 (regra do subject)
    ssl_protocols TLSv1.2 TLSv1.3;

    # Ficheiros do WordPress (volume partilhado com o container wordpress)
    root /var/www/html;
    index index.php;

    # URLs bonitos: se o ficheiro não existe, o WordPress trata do pedido
    location / {
        try_files $uri $uri/ /index.php?$args;
    }

    # Os ficheiros PHP são enviados ao PHP-FPM do container wordpress
    location ~ \.php$ {
        include fastcgi_params;
        fastcgi_pass wordpress:9000;
        fastcgi_param SCRIPT_FILENAME $document_root$fastcgi_script_name;
    }
}
```

| Bloco / linha | Porquê |
|---|---|
| `server { }` | Um "site" virtual |
| `listen 443 ssl` | Escuta na porta 443 com TLS (`[::]` = o mesmo para IPv6). **Não há `listen 80`**: HTTP simples não existe |
| `server_name` | O domínio deste site |
| `ssl_certificate(_key)` | Certificado e chave privada (criados no Dockerfile) |
| `ssl_protocols TLSv1.2 TLSv1.3` | **Regra do subject**: recusa TLSv1.0/1.1 |
| `root /var/www/html` | Onde estão os ficheiros do site. É o **mesmo volume** que o container wordpress usa |
| `index index.php` | Ficheiro a abrir quando se pede uma pasta (`/`) |
| `location /` + `try_files` | Tenta o ficheiro (`$uri`), depois a pasta (`$uri/`), senão passa ao `index.php`. É o que faz funcionar links como `/2026/12/meu-post/` |
| `location ~ \.php$` | Para pedidos que acabam em `.php` (`~` = expressão regular) |
| `include fastcgi_params` | Parâmetros FastCGI padrão (método, query string...) |
| `fastcgi_pass wordpress:9000` | Envia para o PHP-FPM: `wordpress` é o **nome do serviço** |
| `SCRIPT_FILENAME` | Diz ao PHP-FPM que ficheiro executar. Funciona porque o caminho `/var/www/html` é igual nos dois containers |

---

### 2. `Dockerfile`

```dockerfile
FROM debian:bookworm

RUN apt-get update && \
    apt-get install -y --no-install-recommends nginx openssl && \
    rm -rf /var/lib/apt/lists/*

# Certificado TLS auto-assinado para o domínio (passado pelo docker-compose)
ARG DOMAIN_NAME
RUN mkdir -p /etc/nginx/ssl && \
    openssl req -x509 -nodes -days 365 -newkey rsa:2048 \
        -keyout /etc/nginx/ssl/inception.key \
        -out /etc/nginx/ssl/inception.crt \
        -subj "/CN=${DOMAIN_NAME}"

# Remove o site por defeito (escuta na porta 80) e adiciona o nosso
RUN rm -f /etc/nginx/sites-enabled/default
COPY conf/nginx.conf /etc/nginx/conf.d/wordpress.conf

EXPOSE 443

# Corre o nginx em foreground, para ser o PID 1
CMD ["nginx", "-g", "daemon off;"]
```

| Linha | Porquê |
|---|---|
| `ARG DOMAIN_NAME` | Variável **de build**, passada pelo docker-compose (`build: args:`). Evita escrever o domínio à mão no Dockerfile |
| `openssl req -x509` | Cria um certificado auto-assinado |
| `-nodes` | A chave privada não tem password (senão o nginx pedia-a ao arrancar) |
| `-days 365` | Validade de 1 ano |
| `-newkey rsa:2048` | Cria uma chave RSA nova de 2048 bits |
| `-subj "/CN=..."` | *Common Name* = o domínio do certificado (sem perguntas interativas) |
| `rm -f .../sites-enabled/default` | O site por defeito do Debian escuta na **porta 80**; removemos para só haver 443 |
| `COPY ... conf.d/wordpress.conf` | O nginx do Debian carrega automaticamente tudo em `conf.d/*.conf` |
| `EXPOSE 443` | Documenta a porta (quem a abre para fora é o `ports:` do compose) |
| `CMD nginx -g 'daemon off;'` | Por defeito o nginx vai para fundo (daemon). Com `daemon off` fica em foreground como **PID 1**. Não é preciso script |

A chave privada fica dentro da imagem, **não** no repositório git. Como é gerada no build,
não há nenhuma credencial guardada no git.

### 3. `.dockerignore`

```
.git
*.md
```

---

## Testar

O NGINX precisa do WordPress (`fastcgi_pass wordpress:9000`) e o nginx recusa arrancar se
não encontrar esse nome. O teste completo é com o docker-compose. Para já, confirma que a
imagem constrói e que a configuração é válida:

```bash
docker build --build-arg DOMAIN_NAME=tfilipe-.42.fr -t nginx srcs/requirements/nginx
docker rmi nginx
```

## Perguntas para te testares

1. Porque é que o NGINX é o único container com uma porta aberta para fora?
2. O que é um certificado auto-assinado? Porque é que o browser mostra um aviso?
3. Como provas que o servidor recusa TLSv1.1? (ver `08-testes-avaliacao.md`)
4. Porque é que se apaga o `sites-enabled/default`?
5. Como é que o NGINX consegue servir as imagens do WordPress se estão noutro container?
6. O que faz o `try_files`?
7. Porque é que o NGINX não precisa de script de arranque?
