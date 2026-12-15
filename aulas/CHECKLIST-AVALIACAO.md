# Checklist da avaliação do Inception

Feita a partir da folha de avaliação (aulas/avaliacao.txt) e do subject v5.4.

## Como usar

- **Parte A:** perguntas que o avaliador pode fazer. Para cada uma, tenta responder **em voz alta, por palavras tuas, sem olhar**. Só depois abres o "Ver os pontos que a resposta tem de ter" e comparas.
- Marca cada pergunta assim:
  - `[x]` sei explicar sozinho
  - `[~]` sei mais ou menos (preciso de rever)
  - `[ ]` ainda não sei
- **Parte B:** o que o avaliador vai verificar no projeto, com o comando para confirmares tu antes da defesa.
- **Parte C:** as coisas que **acabam a avaliação logo** (nota 0). Estas não podem falhar.
- A coluna "Aula" diz onde a matéria é dada. Repete a checklist no fim de cada aula.

---

Os comandos, com o que fazem, estão em [COMANDOS.md](COMANDOS.md).

## Parte A: perguntas que tens de saber responder

### A1. Docker em geral (folha: "Activity overview") · Aula 1 e 4

- [ ] **Como funciona o Docker?**
  <details><summary>Ver os pontos que a resposta tem de ter</summary>

  O Docker daemon (dockerd) recebe ordens do comando `docker` e cria contentores. Um contentor é um processo isolado que partilha o kernel da máquina, com o seu próprio sistema de ficheiros (vindo de uma imagem), rede e processos. A imagem é construída a partir de um Dockerfile, camada a camada.
  </details>

- [x] **Como funciona o docker compose?**
  <details><summary>Ver os pontos</summary>

  Lê um ficheiro (docker-compose.yml) que descreve vários serviços, a rede, os volumes e os secrets, e cria tudo de uma vez com `docker compose up`. Em vez de escrever vários `docker run` compridos à mão, a configuração fica escrita num ficheiro e pode ser repetida.
  </details>

- [x] **Qual é a diferença entre usar uma imagem com docker compose e sem docker compose?**
  <details><summary>Ver os pontos</summary>

  A imagem é a mesma. Sem compose tens de dar tudo à mão em cada `docker run` (portas, volumes, rede, variáveis, restart) e arrancar os contentores um a um, pela ordem certa. Com compose, isso fica escrito no ficheiro: o compose cria a rede e os volumes, constrói as imagens (`build:`) e arranca os serviços com `depends_on`.
  </details>

- [ ] **Qual é o benefício do Docker comparado com uma VM?**
  <details><summary>Ver os pontos</summary>

  A VM emula uma máquina inteira, com o seu próprio kernel e sistema operativo: é pesada (GB) e lenta a arrancar. O contentor partilha o kernel do host e só leva a aplicação e as bibliotecas: é leve (MB), arranca em segundos e corre igual em qualquer máquina. Em troca, isola menos que uma VM.
  </details>

- [ ] **Porque é que a estrutura de pastas do projeto é assim?** (Makefile na raiz, `srcs/`, `requirements/<serviço>/`, `conf/`, `tools/`, `secrets/`)
  <details><summary>Ver os pontos</summary>

  Uma pasta por serviço, cada uma com o seu Dockerfile (o contexto do build). `conf/` tem ficheiros de configuração e `tools/` tem scripts. `srcs/` junta toda a configuração e o compose. O Makefile na raiz é o ponto de entrada único. `secrets/` fica fora do Git. Assim, qualquer pessoa percebe onde está cada coisa e cada imagem só recebe os seus ficheiros.
  </details>

### A2. Imagens, Dockerfile e PID 1 · Aula 1

- [x] **Diferença entre imagem e contentor?**
  <details><summary>Ver os pontos</summary>

  A imagem é o modelo, só de leitura (o computador montado e desligado). O contentor é uma instância a correr dessa imagem, com uma camada de escrita por cima (o computador ligado). Da mesma imagem podem sair vários contentores.
  </details>

- [~] **Diferença entre `RUN`, `CMD` e `ENTRYPOINT`?**
  <details><summary>Ver os pontos</summary>

  `RUN` corre durante o build e o resultado fica gravado numa camada da imagem. `CMD` e `ENTRYPOINT` correm quando o contentor arranca. `ENTRYPOINT` é o programa fixo. `CMD` é o comando por defeito (ou os argumentos do ENTRYPOINT), que se pode substituir no `docker run`.
  </details>

- [x] **O que é o PID 1 e porque é que o programa principal tem de ficar em primeiro plano (foreground)?**
  <details><summary>Ver os pontos</summary>

  O PID 1 é o primeiro processo do contentor, e o contentor vive enquanto ele viver. Se o programa for para segundo plano (daemon), o processo inicial termina e o contentor pára. Por isso: `daemon off;` no NGINX, `-F` no php-fpm e `exec mariadbd` no script da MariaDB. O `exec` substitui o script pelo programa, que passa a ser o PID 1 e recebe os sinais (por exemplo o `docker stop`).
  </details>

- [x] **Porque é que `tail -f`, `sleep infinity`, `while true` e `bash` são proibidos?**
  <details><summary>Ver os pontos</summary>

  São truques que mantêm o contentor vivo sem que o programa verdadeiro seja o PID 1. Se o NGINX crashar, o `tail` continua vivo, o contentor fica "Up" e o `restart:` nunca dispara. O serviço está morto, mas parece estar bem.
  </details>

- [x] **Porque é que a tag `latest` é proibida?**
  <details><summary>Ver os pontos</summary>

  `latest` é só um nome que aponta para a versão mais recente naquele momento. Hoje é uma versão, amanhã é outra, e o build deixa de ser repetível. Com `debian:bookworm` sabes sempre o que estás a usar.
  </details>

- [x] **Porquê `debian:bookworm`?**
  <details><summary>Ver os pontos</summary>

  O subject pede a penúltima versão estável de Debian ou Alpine. A atual é a trixie (13) e a penúltima é a bookworm (12).
  </details>

- [x] **Como funciona a cache das camadas?**
  <details><summary>Ver os pontos</summary>

  Cada instrução cria uma camada. Se uma linha e tudo o que está acima dela não mudaram, o Docker reutiliza a camada (`CACHED`). Se uma linha mudar, essa linha e todas as que estão abaixo dela são refeitas. Por isso o que é lento e muda pouco (instalar pacotes) fica em cima e o que muda muito (copiar configs) fica em baixo.
  </details>

### A3. Volumes · Aula 2

- [~] **Diferença entre docker volume (named volume) e bind mount?**
  <details><summary>Ver os pontos</summary>

  O bind mount liga diretamente uma pasta do host ao contentor: depende do caminho dessa máquina e o Docker não o gere. O named volume é gerido pelo Docker, tem um nome, aparece em `docker volume ls` e pode ser inspecionado. No projeto usamos named volumes com o driver local e `o=bind` + `device=/home/tfilipe-/data/...`, para os dados ficarem nessa pasta e continuarem a ser named volumes.
  </details>

- [~] **Como é que os dados sobrevivem a um `docker compose down` e a um reboot da VM?**
  <details><summary>Ver os pontos</summary>

  O `down` apaga os contentores, mas não os volumes (a não ser com `-v`). Os ficheiros estão em `/home/tfilipe-/data` no disco do host. Quando os contentores voltam a arrancar, montam os mesmos volumes e encontram os dados lá. O script da MariaDB vê que a base de dados já existe e não a volta a criar.
  </details>

- [~] **O que mostra o `docker volume inspect`?** (o avaliador vai pedir)
  <details><summary>Ver os pontos</summary>

  As opções do volume. Em `Options` tem de aparecer `device: /home/tfilipe-/data/...`.
  </details>

### A4. Redes · Aula 3

- [x] **O que é uma docker network?** (o avaliador pede "em termos simples")
  <details><summary>Ver os pontos</summary>

  É uma rede privada virtual criada pelo Docker, como o router de casa. Os contentores ligados à mesma rede falam uns com os outros, e o Docker tem um DNS que lhes permite encontrarem-se pelo nome do serviço (`mariadb`, `wordpress`). Quem está fora da rede não lhes chega, a não ser pelas portas publicadas.
  </details>

- [x] **Diferença entre docker network e host network?**
  <details><summary>Ver os pontos</summary>

  Com `network: host`, o contentor usa diretamente a rede da máquina: não há isolamento e todas as portas ficam expostas. Com uma docker network (bridge), os contentores ficam isolados e só a porta 443 do NGINX é publicada. `network: host` e `links:` são proibidos (a avaliação acaba).
  </details>

- [x] **Como é que o NGINX fala com o WordPress, e o WordPress com a MariaDB?**
  <details><summary>Ver os pontos</summary>

  Browser → NGINX (443, TLS) → WordPress pelo FastCGI em `wordpress:9000` → MariaDB em `mariadb:3306`. Tudo pela docker network, usando o nome do serviço. Só a porta 443 está aberta para fora.
  </details>

### A5. Segurança: .env, secrets e TLS · Aulas 7 e 8

- [ ] **Diferença entre secrets e variáveis de ambiente? Porque é que as passwords vão para secrets?**
  <details><summary>Ver os pontos</summary>

  As variáveis de ambiente aparecem no `docker inspect` e no `env` dentro do contentor, e são herdadas pelos processos filhos. Os secrets são montados como ficheiros em `/run/secrets/` e só os serviços que os pedem é que os recebem. O `.env` guarda a configuração que não é secreta (domínio, nomes). Nem o `.env` nem os secrets vão para o Git.
  </details>

- [ ] **Como mostras que não há passwords no repositório?**
  <details><summary>Ver os pontos</summary>

  `.gitignore` tem `srcs/.env` e `secrets/*.txt`. Só os ficheiros `*.example` estão no Git. Os Dockerfiles não têm passwords: o script lê-as de `/run/secrets/`.
  </details>

- [ ] **O que é o TLS e como provas que só aceita TLSv1.2 e TLSv1.3?**
  <details><summary>Ver os pontos</summary>

  O TLS cifra a ligação entre o browser e o servidor (é o "S" do HTTPS). No nginx: `ssl_protocols TLSv1.2 TLSv1.3;`. Prova com `openssl s_client -connect tfilipe-.42.fr:443 -tls1_1` (falha) e com `-tls1_2` (liga). O certificado é self-signed, por isso o browser dá um aviso. Isso é permitido.
  </details>

- [ ] **Porque é que o site não abre por http (porta 80)?**
  <details><summary>Ver os pontos</summary>

  Só a porta 443 está publicada no compose e o NGINX só escuta na 443. Na porta 80 não há ninguém a responder.
  </details>

### A6. Serviços · Aulas 5, 6 e 7

- [~] **Como entras na base de dados e mostras que não está vazia?** (o avaliador pede)
  <details><summary>Ver os pontos</summary>

  `docker exec -it mariadb mariadb -u <user> -p` e depois `SHOW DATABASES; USE wordpress; SHOW TABLES; SELECT user_login FROM wp_users;`
  </details>

- [~] **O que faz o script de arranque da MariaDB (init.sh)?**
  <details><summary>Ver os pontos</summary>

  Lê as passwords dos secrets. Se a base de dados ainda não existir no volume, cria as tabelas de sistema. Em todos os arranques garante a base de dados e o utilizador do WordPress (com `'%'` para aceitar ligações de outros contentores) e acerta as passwords do utilizador e do root. No fim faz `exec mariadbd`, para a MariaDB ficar como PID 1.
  </details>

- [ ] **O que é o php-fpm e porque é que o WordPress não tem NGINX lá dentro?**
  <details><summary>Ver os pontos</summary>

  O php-fpm é o programa que executa o código PHP. Recebe os pedidos do NGINX pelo protocolo FastCGI, na porta 9000. O subject pede um serviço por contentor: o NGINX serve e cifra o tráfego, o php-fpm executa o PHP.
  </details>

- [ ] **Porque é que não aparece a página de instalação do WordPress?**
  <details><summary>Ver os pontos</summary>

  O script do contentor instala e configura o WordPress no primeiro arranque (com wp-cli), já com o admin e o segundo utilizador. O admin não pode ter "admin" ou "Admin" no nome.
  </details>

- [ ] **Como é que os contentores reiniciam se crasharem?**
  <details><summary>Ver os pontos</summary>

  Com `restart: unless-stopped` (ou `always`) no compose. Só funciona porque o programa verdadeiro é o PID 1: se ele morre, o contentor pára e o Docker volta a arrancá-lo.
  </details>

### A7. Makefile e mudar a configuração · Aulas 8 e 10

- [ ] **O que faz cada regra do Makefile?** (all, down, clean, fclean, re)
- [ ] **Sabes mudar a porta de um serviço à frente do avaliador?** (por exemplo, o NGINX passar para a 8443)
  <details><summary>Ver os pontos</summary>

  Mudar o `listen` no nginx.conf e o `ports:` no compose (ou o sítio onde a porta está definida), reconstruir com `make re` ou `docker compose up -d --build` e testar com `https://tfilipe-.42.fr:8443`. Saber onde está cada porta antes da defesa.
  </details>

---

## Parte B: o que o avaliador vai verificar (testa tu primeiro)

| Feito | O que se verifica | Como confirmar | Aula |
|---|---|---|---|
| [ ] | `git clone` numa pasta vazia + `make` arranca tudo sem erros | Fazer isto mesmo na VM da escola | 8 |
| [ ] | Makefile na raiz, configs em `srcs/` | `ls -R` | 4 |
| [ ] | Um Dockerfile por serviço, nenhum vazio | `ls srcs/requirements/*/Dockerfile` | 5 a 7 |
| [ ] | Todos começam por `FROM debian:bookworm` | `grep FROM srcs/requirements/*/Dockerfile` | 1 |
| [ ] | Imagem com o mesmo nome do serviço | `docker images` (nginx, wordpress, mariadb) | 4 |
| [ ] | `networks` no compose, sem `network: host` nem `links:` | `docker network ls` | 3 |
| [ ] | `docker compose ps` mostra os 3 contentores | `docker compose -f srcs/docker-compose.yml ps` | 4 |
| [ ] | Só a porta 443 aberta, http não liga | `curl http://tfilipe-.42.fr` falha | 7 |
| [ ] | TLS 1.2/1.3 demonstrado | `openssl s_client ... -tls1_2` | 7 |
| [ ] | https mostra o WordPress já configurado | Browser em `https://tfilipe-.42.fr` | 6 e 7 |
| [ ] | 2 volumes com `/home/tfilipe-/data` | `docker volume inspect <nome>` | 2 |
| [ ] | Admin sem "admin" no nome, 2 utilizadores | Painel WP > Users | 6 |
| [ ] | Comentário com o utilizador normal | Fazer login e comentar | 6 |
| [ ] | Editar uma página no painel e ver no site | Painel WP > Pages | 6 |
| [ ] | Entrar na MariaDB, base de dados não vazia | `docker exec -it mariadb mariadb -u ... -p` | 5 |
| [ ] | Persistência: reboot da VM, `make`, tudo continua lá | Reiniciar a VM mesmo | 2 e 10 |
| [ ] | Mudar a porta de um serviço e continuar a funcionar | Ensaio | 10 |
| [ ] | README.md: 1.ª linha em itálico, Description, Instructions, Resources (com o uso da IA), 4 comparações, em inglês | Ler o ficheiro | 9 |
| [ ] | USER_DOC.md e DEV_DOC.md existem e não estão vazios | Ler | 9 |

---

## Parte C: coisas que acabam a avaliação logo

- [ ] Nenhuma password, credencial ou API key no Git (fora dos secrets criados na avaliação) → **nota 0**
- [ ] Sem `network: host`, `links:` ou `--link`
- [ ] Com a linha `networks` no compose
- [ ] Sem `tail -f`, `sleep infinity`, `while true`, nem `bash`/`sh` soltos, nem nada em segundo plano (`&`) no ENTRYPOINT ou nos scripts
- [ ] Sem tag `latest` e sem imagens prontas (só `debian:bookworm` vinda do Docker Hub)
- [ ] README.md, USER_DOC.md e DEV_DOC.md existem e não estão vazios
- [ ] Nomes de ficheiros e pastas certos
- [ ] Sem lixo no repositório entregue: copiar só o projeto para o repositório da intra, com histórico limpo (nada de `aulas/`, `treino/`, `study/` nem `inception.pdf`)

> Atenção: na avaliação, o avaliador corre um comando de limpeza total do Docker. **Aqui em casa nunca o corras** (apagava os volumes `juno_*`). Na VM da escola não há problema.
