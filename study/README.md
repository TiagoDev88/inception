# Pasta de estudo do Inception

> ⚠️ **Apagar esta pasta antes de enviar para o Vogsphere** (`git rm -r study && git commit`).
> Serve só para estudar e para preparar a avaliação.

## Índice

| Ficheiro | Tema | Estado |
|---|---|---|
| [01-docker-basico.md](01-docker-basico.md) | Imagem vs container, Dockerfile, comandos, PID 1 | ✅ |
| [02-mariadb.md](02-mariadb.md) | Container MariaDB: os 3 ficheiros, teste e perguntas | ✅ |
| [03-wordpress.md](03-wordpress.md) | Container WordPress + PHP-FPM | ✅ |
| [04-nginx.md](04-nginx.md) | Container NGINX + TLS | ✅ |
| [05-docker-compose.md](05-docker-compose.md) | docker-compose, rede, volumes nomeados, .env, secrets | ✅ |
| [06-makefile.md](06-makefile.md) | Makefile | ✅ |
| [07-documentacao.md](07-documentacao.md) | README, USER_DOC, DEV_DOC (o que escrever) | ✅ |
| [08-testes-avaliacao.md](08-testes-avaliacao.md) | Testes para fazer antes da avaliação | ✅ |
| [LINKS.md](LINKS.md) | Todos os links da documentação, com o que procurar em cada um | ✅ |

## Ordem de construção

```
1. MariaDB              ← não depende de ninguém
2. WordPress + PHP-FPM  ← precisa do MariaDB
3. NGINX                ← precisa do WordPress
4. docker-compose.yml   ← junta tudo (rede, volumes, secrets)
5. Makefile
6. README / USER_DOC / DEV_DOC
```

## Como os serviços se ligam

```
Browser ──443/TLS──► NGINX ──9000/FastCGI──► WordPress+PHP-FPM ──3306──► MariaDB
                       │                          │                        │
                       └──── volume do site ──────┘               volume da base de dados
```

- Só o **NGINX** abre uma porta para fora (443).
- O **WordPress** e o **MariaDB** só são visíveis dentro da rede Docker.
- Os containers encontram-se pelo **nome do serviço** (ex.: `mariadb:3306`, `wordpress:9000`).

## Regras do subject (checklist)

- [ ] Projeto feito numa VM, com `docker compose`
- [ ] `Makefile` na raiz; todos os ficheiros de configuração em `srcs/`
- [ ] Um Dockerfile por serviço, escrito por mim; imagem com o **mesmo nome** do serviço
- [ ] Base: **penúltima** versão estável de Debian/Alpine → `debian:bookworm`
- [ ] Proibido: imagens prontas do Docker Hub, tag `latest`
- [ ] NGINX só com TLSv1.2 ou TLSv1.3, única entrada, porta **443**
- [ ] WordPress + php-fpm **sem** nginx; MariaDB **sem** nginx
- [ ] 2 **named volumes** (base de dados e site), dados em `/home/tfilipe-/data`. Bind mounts proibidos
- [ ] Uma docker network; proibido `network: host`, `links:`, `--link`; a linha `networks` tem de existir
- [ ] Containers reiniciam se crasharem (`restart:`)
- [ ] Nada de loops infinitos / hacks: `tail -f`, `bash`, `sleep infinity`, `while true`
- [ ] 2 utilizadores no WordPress; o admin **não** pode conter `admin`/`Admin`/`administrator`
- [ ] Domínio `tfilipe-.42.fr` aponta para o IP local
- [ ] Sem passwords nos Dockerfiles; `.env` obrigatório; Docker secrets recomendados
- [ ] Nenhuma credencial no repositório git
- [ ] `README.md` (em inglês, 1.ª linha em itálico), `USER_DOC.md`, `DEV_DOC.md`

## Perguntas típicas da avaliação

Responde a estas por palavras tuas antes da defesa:

1. Qual a diferença entre uma VM e o Docker?
2. Qual a diferença entre uma imagem e um container?
3. Porque é que o processo principal tem de correr em foreground? O que é o PID 1?
4. Porque é que `tail -f` ou `sleep infinity` são proibidos?
5. Qual a diferença entre `ENTRYPOINT` e `CMD`?
6. Secrets vs variáveis de ambiente: porque usar secrets para passwords?
7. Docker network vs host network?
8. Docker volumes vs bind mounts?
9. Como é que o NGINX fala com o WordPress? E o WordPress com o MariaDB?
10. Como é que os dados sobrevivem a um `docker compose down`?
11. O que acontece se fizeres `docker kill` a um container?
12. Como provas que só TLSv1.2/1.3 são aceites?

## Comandos úteis

```bash
docker ps -a                       # containers (a correr e parados)
docker images                      # imagens
docker logs <nome>                 # output do container
docker exec -it <nome> bash        # entrar num container a correr
docker rm -f <nome>                # apagar container
docker rmi <imagem>                # apagar imagem
docker system prune -a             # limpar tudo o que não está em uso (cuidado)
```
