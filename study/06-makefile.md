# 06 — Makefile

## O que é

O subject: *"A Makefile is also required and must be located at the root of your directory.
It must set up your entire application (i.e., it has to build the Docker images using
docker-compose.yml)."*

Ou seja, `make` na raiz tem de construir e arrancar tudo.

## `Makefile`

```makefile
# Inception: constrói e corre a infraestrutura com docker compose

COMPOSE  = docker compose -f srcs/docker-compose.yml
DATA_DIR = /home/tfilipe-/data
SECRETS  = secrets/db_password.txt secrets/db_root_password.txt secrets/credentials.txt

all: up

# Verifica se os ficheiros ignorados pelo git (.env e secrets) existem
check:
	@for f in srcs/.env $(SECRETS); do \
		if [ ! -f $$f ]; then echo "Missing $$f (copy it from $$f.example)"; exit 1; fi; \
	done

# Cria as pastas de dados, constrói as imagens e arranca os containers
up: check
	mkdir -p $(DATA_DIR)/mariadb $(DATA_DIR)/wordpress
	$(COMPOSE) up -d --build

# Pára e remove os containers (os dados ficam)
down:
	$(COMPOSE) down

# Pára / arranca os containers sem os remover
stop:
	$(COMPOSE) stop

start:
	$(COMPOSE) start

# Mostra o estado dos containers
ps:
	$(COMPOSE) ps

# Segue os logs de todos os containers
logs:
	$(COMPOSE) logs -f

# Remove containers, imagens e volumes (as pastas de dados no host ficam)
clean:
	$(COMPOSE) down --rmi all --volumes

# Apaga também os dados no host (base de dados e ficheiros do site)
fclean: clean
	sudo rm -rf $(DATA_DIR)

re: fclean all

.PHONY: all check up down stop start ps logs clean fclean re
```

⚠️ No Makefile, as linhas dos comandos começam com **TAB**, não espaços.
No VS Code, confirma no canto inferior direito que diz "Tab" quando editas o Makefile.

## Regras

| Regra | O que faz |
|---|---|
| `make` / `make all` | Igual a `make up` |
| `make check` | Falha com uma mensagem clara se faltar o `.env` ou um secret |
| `make up` | Cria `/home/tfilipe-/data/{mariadb,wordpress}`, constrói e arranca tudo em fundo |
| `make down` | Remove os containers e a rede. **Os dados ficam** |
| `make stop` / `make start` | Pausa / retoma sem remover nada |
| `make ps` / `make logs` | Estado / logs |
| `make clean` | Remove containers, imagens e volumes Docker |
| `make fclean` | `clean` + apaga as pastas de dados (o site e a base de dados voltam ao início) |
| `make re` | Recomeça do zero |

## Detalhes que deves saber explicar

- **`$$f`**: no Makefile, `$` é do make. Para o shell receber `$f`, escreve-se `$$f`.
- **`@`** no início de uma linha: o make não mostra o comando, só o resultado.
- **`\`** no fim da linha: o comando continua na linha seguinte (o `for` é um só comando).
- **`mkdir -p`** antes do `up`: o named volume com `device:` exige que a pasta exista.
- **`up -d --build`**: `-d` corre em fundo; `--build` reconstrói as imagens se mudaste algo.
- **`down --rmi all --volumes`**: remove também as imagens construídas e os volumes.
- **`sudo rm -rf`**: os ficheiros de dados pertencem aos utilizadores dos containers
  (`mysql`, `www-data`), por isso o teu utilizador não os consegue apagar sem `sudo`.
- **`.PHONY`**: diz ao make que estas regras não são ficheiros (se existisse um ficheiro
  chamado `clean`, o `make clean` continuava a funcionar).

## Testar

```bash
make            # constrói e arranca
make ps         # 3 containers Up
make down       # pára
make            # arranca de novo: o site continua com os mesmos dados
make fclean     # limpa tudo
```

## Perguntas para te testares

1. Qual a diferença entre `make down`, `make clean` e `make fclean`?
2. Porque é que o `fclean` precisa de `sudo`?
3. Porque é que se escreve `$$f` e não `$f`?
4. O que acontece se correres `make` sem o `srcs/.env`?
