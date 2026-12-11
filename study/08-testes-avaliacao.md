# 08 — Testes para fazer antes da avaliação

Corre tudo isto na VM com a infraestrutura a correr (`make`). Os testes 2 a 8 foram
verificados num ensaio completo do projeto (com outra porta e outras pastas de dados).

## 1. O site funciona

- Firefox da VM → `https://tfilipe-.42.fr` → aceitar o aviso → aparece o WordPress.
- `https://tfilipe-.42.fr/wp-admin` → entrar com o administrador.

## 2. Só HTTPS na porta 443

```bash
docker ps --format '{{.Names}} {{.Ports}}'
# só o nginx tem "0.0.0.0:443->443/tcp"; mariadb e wordpress não publicam nada

curl -I http://tfilipe-.42.fr        # deve falhar (porta 80 fechada)
curl -kI https://tfilipe-.42.fr      # deve responder
```

## 3. Só TLSv1.2 e TLSv1.3

```bash
openssl s_client -connect tfilipe-.42.fr:443 -tls1_2 </dev/null 2>&1 | grep Protocol
openssl s_client -connect tfilipe-.42.fr:443 -tls1_3 </dev/null 2>&1 | grep Protocol
# mostram "Protocol: TLSv1.2" e "Protocol: TLSv1.3"

openssl s_client -connect tfilipe-.42.fr:443 -tls1_1 -cipher 'DEFAULT@SECLEVEL=0' </dev/null 2>&1 | grep -i alert
# deve mostrar "alert protocol version" → o servidor recusa TLSv1.1
```

O `-cipher 'DEFAULT@SECLEVEL=0'` é preciso porque o próprio `openssl` moderno já não deixa
o **cliente** usar TLSv1.1. Sem ele, o erro vem do cliente e não prova nada sobre o servidor.

## 4. PID 1 de cada container

```bash
for c in mariadb wordpress nginx; do echo -n "$c: "; docker exec $c cat /proc/1/cmdline | tr '\0' ' '; echo; done
# mariadb:   mariadbd --user=mysql
# wordpress: php-fpm: master process ...
# nginx:     nginx: master process nginx -g daemon off;
```
Nenhum é `bash`, `tail` ou `sleep`.

## 5. Dois utilizadores no WordPress

```bash
docker exec wordpress wp user list --allow-root --fields=user_login,roles
# o administrador (sem "admin" no nome) e o author
```

## 6. Base de dados

```bash
docker exec -it mariadb mariadb -u root -p
# (password do db_root_password.txt)
SHOW DATABASES;
USE wordpress;
SHOW TABLES;
SELECT user_login FROM wp_users;
```
Sem password, o root é recusado: `docker exec mariadb mariadb -u root` → `Access denied`.

## 7. Volumes, rede e persistência

```bash
docker volume ls                       # srcs_mariadb e srcs_wordpress
docker volume inspect srcs_mariadb     # "device": "/home/tfilipe-/data/mariadb"
docker network ls                      # srcs_inception (bridge)
ls /home/tfilipe-/data/*
```

Persistência:
1. Cria um post ou comentário no site.
2. `make down` e depois `make`.
3. O post continua lá (e o `docker logs wordpress` **não** volta a mostrar "Downloading WordPress").

## 8. Reinício em caso de crash

⚠️ **`docker kill` e `docker stop` não servem para este teste.** Para o Docker, isso é uma
paragem **manual**, e o `restart: unless-stopped` respeita-a (o container fica parado).
Isto foi confirmado no ensaio.

Para simular um crash, faz o processo principal terminar **por dentro**:

```bash
docker exec nginx sh -c 'kill -TERM 1'
docker inspect -f '{{.RestartCount}} {{.State.Status}}' nginx
# passados uns segundos: "1 running" → o Docker reiniciou-o sozinho
```
Funciona igual com `mariadb` e `wordpress`.

Se o avaliador usar `docker kill`, explica a diferença: o subject pede reinício em caso de
**crash**, e o Docker não trata uma paragem pedida pelo utilizador como crash.

## 9. Nenhuma credencial no repositório

```bash
git status --ignored                   # .env e secrets/*.txt aparecem como ignorados
git ls-files | grep -E '\.env$|secrets/.*\.txt$'   # não deve mostrar nada
grep -rniE 'password' srcs/requirements          # só leituras de /run/secrets, nenhum valor
```

## 10. Regras do subject a confirmar à vista

- [ ] `FROM debian:bookworm` em todos os Dockerfiles (nada de `latest`, nada de imagens prontas)
- [ ] `docker images` mostra `mariadb`, `wordpress`, `nginx` (nomes = serviços)
- [ ] Nenhum `tail -f`, `sleep infinity`, `while true` nos Dockerfiles e scripts
- [ ] `networks:` presente no compose; nada de `network: host` nem `links:`
- [ ] Domínio `tfilipe-.42.fr` em `/etc/hosts`
- [ ] README (1.ª linha em itálico), USER_DOC.md, DEV_DOC.md na raiz
- [ ] Pasta `study/` **apagada** antes de enviar para o Vogsphere
