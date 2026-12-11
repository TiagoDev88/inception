# 07 — Documentação: README.md, USER_DOC.md, DEV_DOC.md

Os 3 ficheiros ficam na **raiz** do repositório e são escritos **em inglês**, em Markdown.
Aqui está o que cada um tem de ter (do subject) e as ideias principais em português, para
depois escreveres por palavras tuas.

---

## README.md

**Obrigatório:**

1. **Primeira linha, em itálico, exatamente:**
   ```markdown
   *This project has been created as part of the 42 curriculum by tfilipe-.*
   ```
2. **Description**: o que é o projeto, o objetivo e uma visão geral.
3. **Instructions**: como instalar e correr (pré-requisitos, `.env`, secrets, `make`).
4. **Resources**: referências (documentação, artigos, tutoriais) **e como usaste a IA**:
   para que tarefas e em que partes do projeto.
5. **Project description**, que tem de explicar:
   - o uso do Docker e as fontes incluídas no projeto (o que está em `srcs/`),
   - as principais escolhas de design,
   - e **4 comparações** (abaixo).

### As 4 comparações (ideias para escreveres em inglês)

**Virtual Machines vs Docker**
- A VM virtualiza o hardware e corre um sistema operativo completo, com kernel próprio.
- O container partilha o kernel do host e isola só processos, ficheiros e rede.
- Containers: arrancam em segundos, ocupam MBs, mais fáceis de reproduzir.
- VMs: isolamento mais forte, podem correr outro sistema operativo.
- No projeto usamos os dois: a VM é o host, e os serviços correm em containers dentro dela.

**Secrets vs Environment Variables**
- Variáveis de ambiente: configuração não sensível (domínio, nomes). Visíveis em
  `docker inspect` e herdadas pelos processos.
- Secrets: ficheiros montados em `/run/secrets/`, só nos serviços que os pedem; não
  aparecem no `docker inspect`. Usados para as passwords.
- No projeto: `.env` para configuração, `secrets/` para passwords; ambos fora do git.

**Docker Network vs Host Network**
- Host network: o container usa a rede da máquina diretamente, sem isolamento; todas as
  portas do serviço ficam expostas.
- Docker network (bridge): rede privada para os containers, com DNS interno (nome do
  serviço). Só as portas publicadas com `ports:` ficam acessíveis de fora.
- No projeto: rede `inception`; só o NGINX publica a porta 443.

**Docker Volumes vs Bind Mounts**
- Bind mount: liga uma pasta qualquer do host diretamente ao container; depende da
  estrutura do host; o Docker não o gere.
- Named volume: gerido pelo Docker (`docker volume ls`), com nome, independente do caminho
  no container.
- No projeto: 2 named volumes (`mariadb`, `wordpress`) com `driver_opts` para guardar os
  dados em `/home/tfilipe-/data`, como pede o subject.

### Escolhas de design (exemplos)

- Debian bookworm (penúltima estável) em vez de Alpine: mais familiar, pacotes conhecidos.
- Scripts de arranque com `exec` para o serviço ficar PID 1.
- `healthcheck` + `depends_on: service_healthy` em vez de loops de espera.
- wp-cli para instalar o WordPress automaticamente.
- Certificado auto-assinado gerado no build do NGINX.

---

## USER_DOC.md (documentação para utilizador / administrador)

Tem de explicar, de forma simples:

- **Que serviços existem**: NGINX (HTTPS), WordPress + PHP-FPM, MariaDB.
- **Arrancar e parar**: `make`, `make down`, `make stop`, `make start`.
- **Aceder ao site e ao painel de administração**:
  - site: `https://tfilipe-.42.fr`
  - administração: `https://tfilipe-.42.fr/wp-admin` (ou `/wp-login.php`)
  - aviso do certificado auto-assinado: é esperado.
- **Onde estão e como gerir as credenciais**: `srcs/.env` (nomes) e `secrets/*.txt`
  (passwords); como mudar (editar e fazer `make fclean && make`).
- **Verificar que tudo funciona**: `make ps`, `make logs`, abrir o site.

---

## DEV_DOC.md (documentação para programadores)

Tem de explicar:

- **Preparar o ambiente do zero**: VM com Docker e Docker Compose, `/etc/hosts`
  (`127.0.0.1 tfilipe-.42.fr`), copiar `.env.example` e `secrets/*.example` e preencher.
- **Construir e arrancar** com o Makefile e o Docker Compose (todas as regras).
- **Comandos úteis** para gerir containers e volumes: `docker ps`, `docker logs`,
  `docker exec -it <c> bash`, `docker volume ls`, `docker volume inspect`, etc.
- **Onde ficam os dados e como persistem**: `/home/tfilipe-/data/mariadb` e
  `/home/tfilipe-/data/wordpress`; sobrevivem a `make down`; só são apagados com
  `make fclean`.
