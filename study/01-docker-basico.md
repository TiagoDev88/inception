# 01 — Docker básico

## Imagem vs container

- **Imagem**: a "receita compilada". Ficheiros + programas + configuração, só de leitura.
  Constrói-se com `docker build` a partir de um `Dockerfile`.
- **Container**: uma imagem **a correr**. Pode haver vários containers da mesma imagem.
  Cria-se com `docker run`.

Analogia: a imagem é como um programa compilado; o container é o processo a correr.

## Docker vs VM

| | VM | Docker |
|---|---|---|
| O que virtualiza | Hardware inteiro | Só o espaço do processo (ficheiros, rede, processos) |
| Kernel | Cada VM tem o seu | Todos os containers usam o kernel do host |
| Arranque | Minutos | Segundos |
| Tamanho | GBs | MBs |
| Isolamento | Mais forte | Mais leve |

É por partilharem o kernel que um container `debian:bookworm` corre numa VM Debian 13.

## Instruções do Dockerfile

| Instrução | Quando corre | Para quê |
|---|---|---|
| `FROM` | build | Imagem base (`debian:bookworm`) |
| `RUN` | build | Corre um comando ao construir (ex.: instalar pacotes) |
| `COPY` | build | Copia ficheiros do teu PC para a imagem |
| `EXPOSE` | — | **Documenta** a porta. Não abre nada para fora |
| `ENTRYPOINT` | arranque | O programa principal do container |
| `CMD` | arranque | Argumentos por defeito (ou o comando, se não houver ENTRYPOINT). Substitui-se no `docker run` |

**ENTRYPOINT vs CMD**: o `ENTRYPOINT` é fixo; o `CMD` é o valor por defeito que podes trocar.
Ex.: `docker run teste sleep 300` substitui o `CMD`, mas não o `ENTRYPOINT`.

### Camadas e cache

Cada `RUN`/`COPY` cria uma **camada**. O Docker reaproveita camadas que não mudaram (cache).
Por isso junta-se num só `RUN`:

```dockerfile
RUN apt-get update && \
    apt-get install -y --no-install-recommends pacote && \
    rm -rf /var/lib/apt/lists/*
```

- `update` e `install` juntos: evita usar uma lista de pacotes antiga da cache.
- `rm -rf /var/lib/apt/lists/*`: imagem mais pequena.

### `.dockerignore`

Como o `.gitignore`, mas para o build: ficheiros que **não** são enviados para o Docker
ao construir (ex.: `.git`, ficheiros temporários, secrets).

## Comandos

```bash
docker build -t nome pasta/        # construir imagem a partir de pasta/Dockerfile
docker run --name c1 nome          # criar e correr um container
docker run -d ...                  # em fundo (detached)
docker run -e VAR=valor ...        # passar variável de ambiente
docker ps / docker ps -a           # containers a correr / todos
docker logs c1                     # ver output
docker exec -it c1 bash            # abrir um terminal dentro do container
docker stop c1 / docker rm c1      # parar / apagar
docker rmi nome                    # apagar imagem
```

## PID 1 (muito importante no subject)

- O processo que o container arranca (`ENTRYPOINT`/`CMD`) é o **PID 1** dentro do container.
- **O container vive enquanto o PID 1 viver.** Quando ele termina, o container pára.
  - Exercício de aquecimento: `echo` termina logo → container fica `Exited (0)`.
  - `sleep 300` → o container fica `Up` 5 minutos, e `ps aux` mostra o `sleep` com PID 1.
- O PID 1 recebe os sinais do Docker (ex.: `SIGTERM` no `docker stop`) e deve terminar bem.

### Porque é que `tail -f`, `sleep infinity`, `while true` são proibidos?

Mantêm o container vivo de forma artificial: o PID 1 passa a ser um processo inútil e o
serviço real (nginx, mariadb...) corre "ao lado". Se o serviço crashar, o container continua
`Up` e ninguém repara; o `restart:` deixa de funcionar; os sinais não chegam ao serviço.

### A forma correta

1. O serviço corre em **foreground** (não como daemon em fundo):
   - `nginx -g 'daemon off;'`
   - `php-fpm8.2 -F`
   - `mariadbd` (já corre em foreground)
2. Se houver um script de arranque, ele acaba com **`exec`**:
   ```bash
   exec mariadbd --user=mysql
   ```
   O `exec` **substitui** o processo do script pelo serviço, que fica com o PID 1.
