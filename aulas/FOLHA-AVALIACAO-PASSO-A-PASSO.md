# Folha de avaliação do Inception, passo a passo

Segue **a mesma ordem da folha de avaliação** (aulas/avaliacao.txt). Em cada secção tens:
- **O avaliador faz:** o que ele vai fazer ou pedir.
- **Eu tenho de:** o que tens de mostrar, com os comandos.
- **Perguntas:** o que tens de saber explicar. A resposta está escondida em "Ver resposta": responde primeiro em voz alta e só depois abres.

Marcar: `[x]` está feito / sei explicar · `[~]` mais ou menos · `[ ]` ainda não.
Na folha verdadeira, cada secção tem uma resposta **Yes / No**. Se uma secção falhar, muitas vezes a avaliação acaba ali.

> Versão por temas: aulas/CHECKLIST-AVALIACAO.md

---

## 1. Preliminaries

**O avaliador faz:** confirma que estás presente, faz `git clone` do teu repositório da intra numa pasta vazia e procura credenciais no Git.

**Eu tenho de:**
- [ ] Estar presente na defesa.
- [ ] Ter entregue no repositório da intra (não no GitHub), com os nomes certos de ficheiros e pastas.
- [ ] Não ter **nenhuma** password, credencial ou API key no Git. Só os `*.example` podem lá estar. Se houver uma password: **nota 0**.
  - Confirmar: `git ls-files` não pode mostrar `srcs/.env` nem `secrets/*.txt`.
  - Confirmar: `grep -ri password` nos ficheiros do Git só pode mostrar nomes de variáveis, nunca valores.
- [ ] Ter copiado só o projeto para o repositório da intra, com histórico limpo (sem `aulas/`, `treino/`, `study/`, `inception.pdf`).

**Perguntas:**
- [ ] Onde estão as passwords, se não estão no Git?
  <details><summary>Ver resposta</summary>

  Em ficheiros locais: `srcs/.env` (configuração sem segredos) e `secrets/*.txt` (as passwords). O `.gitignore` deixa-os de fora do Git. No Git só estão os `*.example`, para se saber que ficheiros é preciso criar. Na avaliação, criam-se os ficheiros dos secrets à frente do avaliador.
  </details>

---

## 2. General instructions

**O avaliador faz:** olha para a estrutura e para os ficheiros, corre o comando de limpeza total do Docker (**só na VM da escola, nunca em casa**) e depois corre `make`.

**Eu tenho de:**
- [ ] Ter todos os ficheiros de configuração dentro de `srcs/`, na raiz do repositório.
- [ ] Ter o `Makefile` na raiz.
- [ ] Não ter `network: host` nem `links:` no docker-compose.yml. **Se tiver, a avaliação acaba.**
- [ ] Ter a linha `networks:` no docker-compose.yml. **Se não tiver, a avaliação acaba.**
- [ ] Não ter `--link` no Makefile nem nos scripts.
- [ ] Não ter `tail -f` nem nada em segundo plano (`&`) no ENTRYPOINT.
- [ ] Não usar `bash` ou `sh` soltos (por exemplo `nginx & bash`). Só se pode usá-los para correr um script.
- [ ] Ter todos os Dockerfiles a começar por `FROM debian:bookworm` (a penúltima estável).
- [ ] Não ter nenhum loop infinito nos scripts: nada de `sleep infinity`, `tail -f /dev/null`, `tail -f /dev/random` ou `while true`.
- [ ] Ter um `make` que constrói e arranca tudo sem erros, a partir de uma máquina limpa.

Para confirmar antes da defesa:
```bash
grep -rnE "network_mode|network: host|links:|--link" srcs Makefile
grep -rnE "tail -f|sleep infinity|while true| &$" srcs
grep -n FROM srcs/requirements/*/Dockerfile
```

**Perguntas:**
- [ ] Porque é que `tail -f`, `sleep infinity` e `while true` são proibidos?
  <details><summary>Ver resposta</summary>

  Mantêm o contentor vivo sem que o programa verdadeiro seja o PID 1. Se o NGINX crashar, o `tail` continua vivo: o contentor fica "Up", o `restart:` nunca dispara e o serviço está morto sem ninguém dar por isso.
  </details>
- [ ] O que é o PID 1 e como é que cada um dos teus serviços fica em primeiro plano?
  <details><summary>Ver resposta</summary>

  O PID 1 é o primeiro processo do contentor, e o contentor vive enquanto ele viver. NGINX: `daemon off;`. php-fpm: `-F`. MariaDB: o script acaba com `exec mariadbd`. O `exec` troca o script pelo programa, que passa a ser o PID 1 e recebe os sinais do `docker stop`.
  </details>
- [ ] Porquê `debian:bookworm` e não `debian:latest`?
  <details><summary>Ver resposta</summary>

  O subject pede a penúltima versão estável: a atual é a trixie (13) e a penúltima é a bookworm (12). A tag `latest` é proibida porque muda com o tempo e o build deixa de ser repetível.
  </details>

---

## 3. Mandatory part: Activity overview

**O avaliador faz:** pede-te para explicar, em termos simples, quatro coisas.

**Perguntas:**
- [ ] Como funcionam o Docker e o docker compose?
  <details><summary>Ver resposta</summary>

  Docker: o comando `docker` dá ordens ao daemon (dockerd), que constrói imagens a partir de Dockerfiles e cria contentores. Um contentor é um processo isolado que partilha o kernel da máquina e tem o seu próprio sistema de ficheiros, rede e processos. Docker compose: lê o docker-compose.yml, onde estão os serviços, a rede, os volumes e os secrets, e cria tudo de uma vez com `docker compose up`.
  </details>
- [ ] Qual é a diferença entre uma imagem usada com docker compose e sem docker compose?
  <details><summary>Ver resposta</summary>

  A imagem é a mesma. Sem compose escreves tudo à mão em cada `docker run` (portas, volumes, rede, variáveis, restart) e arrancas os contentores um a um, pela ordem certa. Com compose, isso fica escrito num ficheiro: é repetível, cria a rede e os volumes sozinho, constrói as imagens e respeita o `depends_on`.
  </details>
- [ ] Qual é o benefício do Docker comparado com as VMs?
  <details><summary>Ver resposta</summary>

  A VM emula uma máquina inteira, com o seu próprio kernel e sistema operativo: é pesada e lenta a arrancar. O contentor partilha o kernel do host e só leva a aplicação e as bibliotecas: é leve, arranca em segundos e corre igual em todo o lado. Em troca, isola menos.
  </details>
- [ ] Porque é que a estrutura de pastas exigida pelo projeto é assim?
  <details><summary>Ver resposta</summary>

  Uma pasta por serviço em `srcs/requirements/`, cada uma com o seu Dockerfile (o contexto do build), `conf/` para as configurações e `tools/` para os scripts. `srcs/` junta toda a configuração e o compose, o Makefile na raiz é o ponto de entrada único e `secrets/` fica fora do Git. Qualquer pessoa percebe onde está cada coisa, e cada imagem só recebe os seus próprios ficheiros.
  </details>

---

## 4. README check

**O avaliador faz:** abre o README.md. **Se faltar alguma coisa, a avaliação acaba.**

**Eu tenho de:**
- [ ] Ter o README.md na raiz, escrito em inglês.
- [ ] Ter a 1.ª linha em itálico: `*This project has been created as part of the 42 curriculum by tfilipe-.*`
- [ ] Ter a secção **Description**: o objetivo do projeto, o uso do Docker, as fontes incluídas e as escolhas de design, mais as 4 comparações:
  - [ ] Virtual Machines vs Docker
  - [ ] Secrets vs Environment Variables
  - [ ] Docker Network vs Host Network
  - [ ] Docker Volumes vs Bind Mounts
- [ ] Ter a secção **Instructions**: como instalar e correr.
- [ ] Ter a secção **Resources**: referências **e** como a IA foi usada (em que tarefas e em que partes do projeto).

---

## 5. Documentation check

**O avaliador faz:** abre o USER_DOC.md e o DEV_DOC.md. **Se faltar algum ou estiver vazio, a avaliação acaba.**

**Eu tenho de:**
- [ ] Ter o USER_DOC.md na raiz: arrancar e parar a stack, aceder ao site e ao painel de admin, gerir as credenciais, verificações básicas.
- [ ] Ter o DEV_DOC.md na raiz: pré-requisitos, setup, uso do Makefile, comandos do docker compose, onde ficam os dados e como persistem.

---

## 6. Simple setup

**O avaliador faz:** abre o browser em `https://tfilipe-.42.fr` e tenta também `http://tfilipe-.42.fr`.

**Eu tenho de:**
- [ ] Ter o NGINX acessível **só** pela porta 443.
- [ ] Usar um certificado SSL/TLS (pode ser self-signed: o aviso do browser é normal).
- [ ] Mostrar o WordPress já instalado e configurado. **Não pode aparecer a página de instalação.**
- [ ] Garantir que `http://tfilipe-.42.fr` **não** liga.

```bash
curl -k https://tfilipe-.42.fr     # devolve o HTML do WordPress
curl http://tfilipe-.42.fr         # tem de falhar (connection refused)
```

**Perguntas:**
- [ ] Porque é que o http não funciona?
  <details><summary>Ver resposta</summary>

  Só a porta 443 está publicada no compose e o NGINX só escuta na 443 com SSL. Na porta 80 não há ninguém a responder.
  </details>
- [ ] Porque é que não aparece a página de instalação do WordPress?
  <details><summary>Ver resposta</summary>

  O script do contentor do WordPress instala e configura tudo com o wp-cli no primeiro arranque, incluindo os dois utilizadores.
  </details>

---

## 7. Docker Basics

**O avaliador faz:** abre os Dockerfiles, vê as imagens e corre o Makefile.

**Eu tenho de:**
- [ ] Ter um Dockerfile por serviço, **nenhum vazio**.
- [ ] Ter escrito os Dockerfiles eu próprio e construído as minhas imagens (sem imagens prontas, só `debian:bookworm`).
- [ ] Ter todos os Dockerfiles a começar por `FROM debian:bookworm`.
- [ ] Ter as imagens com **o mesmo nome do serviço**: `nginx`, `wordpress`, `mariadb`.
- [ ] Ter um Makefile que monta tudo pelo docker compose, sem crashes.

```bash
docker images        # nomes: nginx, wordpress, mariadb (sem latest)
```

**Perguntas:**
- [ ] Qual é a diferença entre imagem e contentor?
  <details><summary>Ver resposta</summary>

  A imagem é o modelo, só de leitura (o computador montado e desligado). O contentor é a imagem a correr, com uma camada de escrita por cima (o computador ligado). Da mesma imagem saem vários contentores.
  </details>
- [ ] Explica o teu Dockerfile linha a linha (FROM, RUN, COPY, EXPOSE, ENTRYPOINT/CMD).
  <details><summary>Ver resposta</summary>

  `RUN` corre no build e o resultado fica gravado na imagem. `COPY` põe ficheiros do projeto dentro da imagem. `EXPOSE` documenta a porta. `ENTRYPOINT`/`CMD` dizem o que corre no arranque. As linhas lentas que mudam pouco (instalar pacotes) ficam em cima, por causa da cache das camadas.
  </details>

---

## 8. Docker Network

**O avaliador faz:** procura a rede no docker-compose.yml e corre `docker network ls`. Pede-te para explicar o que é.

**Eu tenho de:**
- [ ] Ter a rede definida no compose e todos os serviços ligados a ela.
- [ ] Ver a rede no `docker network ls`.

**Perguntas:**
- [ ] O que é uma docker network, em termos simples?
  <details><summary>Ver resposta</summary>

  É uma rede privada virtual criada pelo Docker, como o router de casa. Os contentores da mesma rede falam entre si e encontram-se pelo nome do serviço (o Docker tem um DNS interno). Quem está fora só entra pelas portas publicadas, e no projeto é só a 443 do NGINX.
  </details>
- [ ] Qual é a diferença entre docker network e host network?
  <details><summary>Ver resposta</summary>

  Com host network, o contentor usa a rede da máquina diretamente: não há isolamento e todas as portas ficam expostas. Com uma docker network ficam isolados e só se abre o que se quer. `network: host` é proibido.
  </details>
- [ ] Como é que os teus contentores falam uns com os outros?
  <details><summary>Ver resposta</summary>

  Browser → NGINX:443 → `wordpress:9000` (FastCGI) → `mariadb:3306`. Usam o nome do serviço, pela docker network.
  </details>

---

## 9. NGINX with SSL/TLS

**O avaliador faz:** vê o Dockerfile, corre `docker compose ps`, tenta o http (porta 80) e pede-te para demonstrar o TLS.

**Eu tenho de:**
- [ ] Ter o Dockerfile do NGINX.
- [ ] Ver o contentor no `docker compose ps` (a flag `-p` é permitida).
- [ ] Garantir que o http na porta 80 não liga.
- [ ] Mostrar o WordPress configurado em `https://tfilipe-.42.fr/`.
- [ ] Demonstrar o TLSv1.2 ou o TLSv1.3:

```bash
openssl s_client -connect tfilipe-.42.fr:443 -tls1_2   # liga
openssl s_client -connect tfilipe-.42.fr:443 -tls1_3   # liga
openssl s_client -connect tfilipe-.42.fr:443 -tls1_1   # tem de falhar
```

**Perguntas:**
- [ ] O que é o TLS e onde está configurado?
  <details><summary>Ver resposta</summary>

  O TLS cifra a ligação entre o browser e o servidor (é o "S" do HTTPS). No nginx.conf: `listen 443 ssl;`, `ssl_protocols TLSv1.2 TLSv1.3;` e os caminhos do certificado e da chave, criados com `openssl` no build ou no arranque.
  </details>

---

## 10. WordPress with php-fpm and its volume

**O avaliador faz:** vê o Dockerfile, `docker compose ps`, `docker volume ls` e `docker volume inspect`, faz um comentário, entra como admin e edita uma página.

**Eu tenho de:**
- [ ] Ter o Dockerfile do WordPress **sem NGINX lá dentro**.
- [ ] Ver o contentor no `docker compose ps`.
- [ ] Mostrar no `docker volume inspect <volume do wordpress>` o caminho `/home/tfilipe-/data/...`.
- [ ] Adicionar um comentário com o utilizador normal do WordPress.
- [ ] Entrar com o admin. **O nome do admin não pode conter `admin` nem `Admin`** (nada de `admin`, `administrator`, `Admin-login` ou `admin-123`).
- [ ] Editar uma página no painel e ver a alteração no site.

**Perguntas:**
- [ ] O que é o php-fpm e porque é que não tem NGINX junto?
  <details><summary>Ver resposta</summary>

  O php-fpm executa o código PHP. Recebe os pedidos do NGINX pelo FastCGI, na porta 9000. O subject pede um serviço por contentor, e assim cada um pode ser reiniciado e trocado sem mexer no outro.
  </details>
- [ ] Qual é a diferença entre named volume e bind mount, e porque é que o teu é um named volume mesmo estando em `/home/tfilipe-/data`?
  <details><summary>Ver resposta</summary>

  O bind mount liga diretamente uma pasta do host, e o Docker não o gere. O named volume é gerido pelo Docker, tem um nome e aparece no `docker volume ls`. O nosso usa o driver local com `type: none`, `o: bind` e `device: /home/tfilipe-/data/...`: continua a ser um named volume, mas guarda os ficheiros nessa pasta.
  </details>

---

## 11. MariaDB and its volume

**O avaliador faz:** vê o Dockerfile, `docker compose ps` e `docker volume inspect`, e pede-te para entrar na base de dados.

**Eu tenho de:**
- [ ] Ter o Dockerfile da MariaDB **sem NGINX lá dentro**.
- [ ] Ver o contentor no `docker compose ps`.
- [ ] Mostrar no `docker volume inspect <volume da base de dados>` o caminho `/home/tfilipe-/data/...`.
- [ ] Entrar na base de dados e mostrar que **não está vazia**:

```bash
docker exec -it mariadb mariadb -u <MYSQL_USER> -p
```
```sql
SHOW DATABASES;
USE wordpress;
SHOW TABLES;
SELECT user_login FROM wp_users;
```

**Perguntas:**
- [ ] Como se faz login na base de dados? (pedido na folha)
  <details><summary>Ver resposta</summary>

  Entra-se no contentor com `docker exec` e corre-se o cliente `mariadb` com o utilizador do `.env` e a password do secret. O root só entra a partir de dentro do contentor (`'root'@'localhost'`). O utilizador do WordPress tem `'%'` para poder ligar-se a partir do contentor do WordPress.
  </details>
- [ ] O que faz o teu `init.sh`?
  <details><summary>Ver resposta</summary>

  Lê as passwords de `/run/secrets/`. Se a base de dados ainda não existir no volume, cria as tabelas de sistema, a base de dados, o utilizador do WordPress e a password do root (em modo bootstrap). No fim faz `exec mariadbd`, para a MariaDB ficar como PID 1. No segundo arranque salta a criação, porque os dados já estão no volume.
  </details>

---

## 12. Persistence

**O avaliador faz:** reinicia a **máquina virtual**, volta a lançar o projeto e verifica que tudo funciona e que as alterações feitas antes (o comentário e a página editada) continuam lá.

**Eu tenho de:**
- [ ] Ter testado isto na VM antes da defesa: reboot, `make`, o site abre e as alterações continuam lá.
- [ ] Garantir que o Docker arranca sozinho com a VM (`systemctl is-enabled docker`).

**Perguntas:**
- [ ] Porque é que os dados sobrevivem ao reboot?
  <details><summary>Ver resposta</summary>

  Os dados não estão dentro dos contentores: estão nos named volumes, ou seja em `/home/tfilipe-/data` no disco da VM. Os contentores voltam a montar os mesmos volumes e encontram tudo lá. Os scripts veem que já está instalado e não o voltam a criar.
  </details>

---

## 13. Configuration modification

**O avaliador faz:** escolhe um serviço e uma porta nova (livre) e pede-te para mudar a configuração. Tens de reconstruir e reiniciar, e o serviço tem de continuar a funcionar.

**Eu tenho de:**
- [ ] Saber **onde está cada porta**: NGINX (`listen` no nginx.conf + `ports:` no compose), php-fpm (`listen` no www.conf + `fastcgi_pass` no nginx.conf), MariaDB (`port` no 50-server.cnf + a ligação no wp-config).
- [ ] Ter ensaiado pelo menos a mudança do NGINX (443 → 8443) e a do WordPress (9000 → outra).
- [ ] Saber reconstruir: `make re` ou `docker compose -f srcs/docker-compose.yml up -d --build`.

**Perguntas:**
- [ ] Se mudares a porta do php-fpm, que ficheiros tens de alterar e porquê?
  <details><summary>Ver resposta</summary>

  O `listen` do php-fpm (www.conf), para ele escutar na porta nova, e o `fastcgi_pass wordpress:<porta>` do NGINX, para o NGINX saber onde bater. Se só mudares um dos dois, deixam de se encontrar. Depois é reconstruir as imagens.
  </details>

---

## 14. Bonus (só contam se a parte obrigatória estiver perfeita)

- [ ] Redis cache para o WordPress
- [ ] Servidor FTP para o volume do WordPress
- [ ] Site estático (sem PHP)
- [ ] Adminer
- [ ] Um serviço à escolha (justificado na defesa)

---

> **Atenção:** o comando de limpeza total que o avaliador corre na secção 2 **nunca se corre em casa**, porque apagava os volumes `juno_*` do outro projeto. Na VM da escola não há problema.
