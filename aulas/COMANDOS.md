# Comandos do Inception: folha de consulta

Só estão aqui os comandos que já usei ou que a avaliação pede. Vai crescendo a cada aula.

**Como ler:** o que está entre `< >` é para substituir (por exemplo `<nome>` passa a `mariadb`).

## Primeiro: quando algo corre mal

| Passo | Comando | O que me diz |
|---|---|---|
| 1 | `docker ps -a` | o contentor está `Up`, `Exited` ou `Restarting`? |
| 2 | `docker logs <contentor>` | o que o programa escreveu antes de parar |
| 3 | `docker exec -it <contentor> bash` | entrar para espreitar (só se estiver `Up`) |

## `docker` ou `docker compose`?

| | `docker ...` | `docker compose ...` |
|---|---|---|
| Fala de | qualquer contentor, pelo **nome do contentor** | os serviços do meu projeto, pelo **nome do serviço** |
| Onde corro | em qualquer pasta | na pasta do `docker-compose.yml` (`srcs/`), ou com `-f srcs/docker-compose.yml` |
| Ver erros | `docker logs mariadb` | `docker compose logs mariadb` |

## Imagens

| Comando | Para que serve | Nota |
|---|---|---|
| `docker build -t <nome>:<tag> <pasta>` | construir uma imagem a partir do Dockerfile da pasta | sem `:tag` fica `latest`, que é proibida |
| `docker images` | listar as imagens | |
| `docker history <imagem>` | ver as camadas e o tamanho de cada uma | |
| `docker rmi <imagem>` | apagar uma imagem | |

## Contentores

| Comando | Para que serve | Nota |
|---|---|---|
| `docker run -d --name <nome> <imagem>` | **criar** e ligar um contentor novo | `-d` = em segundo plano |
| `docker run -it <imagem> bash` | criar um contentor e usar o teclado e o ecrã | com `ENTRYPOINT`, o `bash` é só um argumento |
| `-p <fora>:<dentro>` | (opção do `run`) abrir uma porta do meu computador | no projeto só o NGINX (443) |
| `-e NOME=valor` | (opção do `run`) passar uma variável | |
| `-v <volume ou pasta>:<caminho no contentor>` | (opção do `run`) ligar um volume ou uma pasta | `:ro` = só leitura |
| `docker ps` / `docker ps -a` | ver os que estão a correr / todos | |
| `docker logs <nome>` | ler o que o contentor escreveu | `-f` para acompanhar, sai com Ctrl+C |
| `docker exec -it <nome> bash` | abrir um `bash` extra num contentor a correr | `exit` não pára o contentor |
| `docker exec <nome> cat /proc/1/comm` | ver quem é o PID 1 | funciona em todos; o `ps aux` não existe no `nginx` |
| `docker top <nome>` | ver os processos, com o PID que têm na VM | |
| `docker stop <nome>` / `docker start <nome>` | desligar / voltar a ligar o mesmo | |
| `docker start -ai <nome>` | ligar e ficar preso ao programa principal | |
| `docker rm <nome>` / `docker rm -f <nome>` | apagar um parado / apagar mesmo a correr | a imagem fica |

## Compose

| Comando | Para que serve | Nota |
|---|---|---|
| `docker compose up -d --build` | construir o que mudou e ligar tudo | sem `--build` usa as imagens antigas |
| `docker compose ps` | estado dos serviços | o avaliador usa |
| `docker compose logs <serviço>` | erros de um serviço | |
| `docker compose exec <serviço> bash` | entrar num serviço | |
| `docker compose stop` / `start` | desligar / ligar, sem apagar | |
| `docker compose down` | apagar contentores e rede | os volumes ficam |
| `docker compose down -v` | apagar também os volumes | **cuidado**: perco o volume |
| `docker compose config` | ver o ficheiro já com as variáveis preenchidas | |

## Volumes e redes

| Comando | Para que serve | Nota |
|---|---|---|
| `docker volume ls` | listar os volumes | |
| `docker volume inspect <nome>` | ver onde guarda os dados | procurar `device` em `Options`: `/home/tfilipe-/data/...` |
| `docker volume rm <nome>` | apagar um volume | a pasta do `device` não é apagada |
| `docker network ls` | listar as redes | |
| `docker network inspect <nome>` | ver quem está na rede | |

## MariaDB

| Comando | Para que serve |
|---|---|
| `docker exec -it mariadb mariadb -u <user> -p` | entrar na base de dados (pede a password) |
| `SHOW DATABASES;` | ver as bases de dados |
| `USE wordpress;` | escolher a do WordPress |
| `SHOW TABLES;` | ver as tabelas |
| `SELECT user_login FROM wp_users;` | ver os utilizadores do WordPress |
| `exit` | sair |

## Git (casa e escola)

| Comando | Para que serve |
|---|---|
| `git pull` | trazer o que há de novo (**ao começar**) |
| `git status` | ver o que mudou |
| `git add <ficheiros>` | escolher o que vai no commit |
| `git commit -m "mensagem"` | guardar |
| `git push` | enviar para o GitHub (**antes de sair**) |

## Limpar, sempre pelo nome

Em casa **nunca** `docker system prune -a` nem o comando de limpeza total da folha de avaliação: há volumes `juno_*` de outro projeto.
