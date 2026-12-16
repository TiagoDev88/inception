# Ensaio da avaliação do Inception

Cópia da folha de avaliação, em português e pela mesma ordem. Este ficheiro **não vai** para o repositório da intra.

## Como usar

1. Abre este ficheiro em modo de pré-visualização (VS Code: `Ctrl+Shift+V`). Sem isso, as respostas ficam à vista.
2. Lê o pedido e faz ou responde **em voz alta, sem abrir nada**.
3. Só depois abre "Ver resposta" e compara.
4. No fim de cada secção, escreve o resultado na tabela do fim: **Sim**, **Com ajuda** ou **Não**.

⛔ = na avaliação verdadeira, se falhar, a avaliação **acaba ali**.

---

## 1. Preliminares ⛔

> O aluno tem de estar presente. O repositório é clonado para uma pasta vazia. Não pode haver passwords no Git.

**1.1** Apaga a versão antiga do projeto, para começares do zero.

<details><summary>Ver resposta</summary>

Na pasta da versão antiga, por exemplo:

```bash
cd ~/inception
make fclean
```

Apaga contentores, imagens, volumes, rede e os dados em `/home/tfilipe-/data`. Pede a password do `sudo`.
</details>

**1.2** Clona o repositório para uma pasta vazia.

<details><summary>Ver resposta</summary>

```bash
git clone <url-do-repositório> <pasta-nova>
cd <pasta-nova>
```
</details>

**1.3** Mostra que não há passwords no Git.

<details><summary>Ver resposta</summary>

```bash
git ls-files srcs secrets
```

Só podem aparecer `srcs/.env.example` e `secrets/*.txt.example`. **Não** podem aparecer `srcs/.env` nem `secrets/*.txt`.
</details>

**1.4** Onde estão as passwords, se não estão no Git? Porquê?

<details><summary>Ver resposta</summary>

Estão em ficheiros locais, na pasta `secrets/`, que o `.gitignore` deixa de fora do Git. São dados sensíveis: quem visse o repositório ficava com elas. No Git só há exemplos, e os ficheiros verdadeiros são criados na hora.
</details>

---

## 2. Instruções gerais ⛔

> O avaliador vê os ficheiros antes de correr o projeto.

**2.1** Mostra que o `Makefile` está na raiz e que a configuração está toda dentro de `srcs/`.

<details><summary>Ver resposta</summary>

```bash
ls
ls -R srcs
```
</details>

**2.2** O avaliador limpa o Docker todo. O que faz esse comando?

<details><summary>Ver resposta</summary>

```bash
docker stop $(docker ps -qa); docker rm $(docker ps -qa); docker rmi -f $(docker images -qa); docker volume rm $(docker volume ls -q); docker network rm $(docker network ls -q) 2>/dev/null
```

Para e apaga todos os contentores, e depois apaga todas as imagens, volumes e redes. Se não houver nada para apagar, aparecem erros, e é normal.

⚠️ **Só na VM da escola. Nunca em casa**, porque apaga os volumes `juno_*` do outro projeto.
</details>

**2.3** Mostra no `docker-compose.yml` que há uma rede, e que não há `network: host` nem `links:`. Mostra também que não há `--link` no `Makefile` nem nos scripts.

<details><summary>Ver resposta</summary>

```bash
grep -n "networks:" srcs/docker-compose.yml
grep -rnE "network_mode|network: host|links:|--link" Makefile srcs
```

O primeiro mostra linhas. O segundo não pode mostrar nada.
</details>

**2.4** Que imagem base usas, e porquê essa?

<details><summary>Ver resposta</summary>

```bash
grep -n FROM srcs/requirements/*/Dockerfile
```

`debian:bookworm` (Debian 12), nos três. É a **penúltima versão estável** do Debian, e o subject obriga a isso. Não uso `latest` porque muda com o tempo.

Atenção: não é a imagem base que faz os serviços falarem entre si. Isso é a rede.
</details>

**2.5** Mostra que não há loops infinitos nem comandos em segundo plano.

<details><summary>Ver resposta</summary>

```bash
grep -rnE "tail -f|sleep infinity|while true|[^&]&$" srcs
```

Não pode mostrar nada.
</details>

**2.6** O que é o PID 1? Como é que cada serviço fica a correr em primeiro plano?

<details><summary>Ver resposta</summary>

É o processo principal do contentor. Se ele acabar, o contentor para.

| Serviço | Como fica em primeiro plano | Onde |
|---|---|---|
| NGINX | `daemon off;` | `Dockerfile` |
| WordPress | `exec php-fpm8.2 -F` | `setup.sh` |
| MariaDB | `exec mariadbd --user=mysql` | `init.sh` |

O `exec` troca o script pelo programa, que assim passa a ser o PID 1.

Para mostrar (com o projeto a correr):

```bash
docker exec nginx cat /proc/1/comm
docker exec wordpress cat /proc/1/comm
docker exec mariadb cat /proc/1/comm
```

Tem de aparecer `nginx`, `php-fpm8.2` e `mariadbd`.

Com um `tail -f`, o contentor continuava ligado mesmo com o serviço morto, e o Docker não o reiniciava.
</details>

**2.7** Prepara o que falta e arranca o projeto.

<details><summary>Ver resposta</summary>

```bash
cp ~/inception-config/.env srcs/
cp ~/inception-config/*.txt secrets/
make
docker logs -f wordpress
```

Espera por `Created user 2` e sai com `Ctrl+C`.

Se algo falhar: `docker ps -a` e depois `docker logs <contentor>`.
</details>

---

## 3. Explicar o projeto

> O aluno explica por palavras simples.

**3.1** Como funcionam o Docker e o Docker Compose?

<details><summary>Ver resposta</summary>

- **Docker:** corre programas isolados em contentores. O `Dockerfile` é a receita, a **imagem** é o resultado do build, e o **contentor** é a imagem a correr.
- **Compose:** é o team leader. Lê o `docker-compose.yml` e cria os serviços, a rede, os volumes e os secrets com um só comando.
</details>

**3.2** Qual é a diferença entre uma imagem usada **com** Compose e **sem** Compose?

<details><summary>Ver resposta</summary>

**A imagem é a mesma.** Muda a forma de a usar:

- **Sem Compose:** faço tudo à mão: `docker build`, `docker network create`, `docker volume create` e um `docker run` por contentor, com as opções todas e pela ordem certa.
- **Com Compose:** fica tudo escrito num ficheiro, e basta um comando.

Os comandos à mão estão no `DEV_DOC.md`, em "Manual Docker commands".
</details>

**3.3** Qual é a vantagem do Docker em relação a uma máquina virtual?

<details><summary>Ver resposta</summary>

A VM tem um sistema operativo inteiro, com o seu próprio kernel. O contentor **partilha o kernel da máquina**. Por isso é mais leve e arranca em segundos. Em troca, está menos isolado do que uma VM.
</details>

**3.4** Porque é que as pastas do projeto estão organizadas assim?

<details><summary>Ver resposta</summary>

O subject pede, mas a razão é esta:

- **Uma pasta por serviço**, com `Dockerfile`, `conf/` e `tools/`. Posso mexer num serviço sem tocar nos outros, e cada imagem só recebe os seus ficheiros.
- **`srcs/`** junta toda a configuração.
- **`secrets/`** fica à parte, para as passwords não irem para o Git.
- **`Makefile`** na raiz, para arrancar tudo com um comando.
</details>

---

## 4. README ⛔

> `README.md` na raiz, com a primeira linha certa e as secções pedidas.

**4.1** Mostra a primeira linha e as três secções obrigatórias.

<details><summary>Ver resposta</summary>

```bash
head -1 README.md
grep -n "^## " README.md
```

- Primeira linha, em itálico: `*This project has been created as part of the 42 curriculum by tfilipe-.*`
- Secções: **Description**, **Instructions** e **Resources**.
</details>

**4.2** Onde explicas como usaste a IA? Para que a usaste?

<details><summary>Ver resposta</summary>

Em **Resources**, na parte **AI usage**. Lá está escrito: aprender, procurar documentação, propor código, rever erros e escrever a documentação.

Responde com o que fizeste mesmo. O avaliador pode abrir qualquer ficheiro e pedir para explicares uma linha.
</details>

**4.3** Explica as quatro comparações do README.

<details><summary>Ver resposta</summary>

| Comparação | Resposta curta |
|---|---|
| VM / Docker | A VM tem kernel próprio, o contentor partilha o da máquina |
| Secrets / variáveis de ambiente | As variáveis aparecem no `docker inspect`. Os secrets são ficheiros em `/run/secrets` e não aparecem lá |
| Rede Docker / rede do host | A rede Docker é privada e só abre as portas que eu quero. Na do host não há isolamento |
| Volume / bind mount | O volume tem nome e é gerido pelo Docker. O bind mount é só uma pasta da máquina ligada ao contentor |
</details>

---

## 5. Documentação ⛔

> `USER_DOC.md` e `DEV_DOC.md` na raiz, com conteúdo.

**5.1** Abre os dois. Para quem é cada um e o que tem?

<details><summary>Ver resposta</summary>

- **`USER_DOC.md`**, para quem usa ou administra o site: ligar e desligar, abrir o site e o painel, gerir as passwords e fazer verificações simples.
- **`DEV_DOC.md`**, para quem desenvolve: preparar tudo do zero, usar o `Makefile` e o Compose, e saber onde ficam os dados.
</details>

---

## 6. Configuração simples

> O site abre só por HTTPS, na porta 443, e o WordPress já está instalado.

**6.1** Abre o site no browser. Porque aparece um aviso?

<details><summary>Ver resposta</summary>

`https://tfilipe-.42.fr`

O aviso aparece porque o certificado é **self-signed**: fui eu que o criei, e não uma entidade que o browser conhece. A ligação é cifrada na mesma. Tem de aparecer o site, e **não** a página de instalação.
</details>

**6.2** Mostra que por HTTP não abre, e diz porquê.

<details><summary>Ver resposta</summary>

```bash
curl http://tfilipe-.42.fr
```

Tem de falhar. Só a porta 443 está aberta no `docker-compose.yml`, por isso na porta 80 ninguém responde.
</details>

**6.3** Porque não aparece a página de instalação do WordPress?

<details><summary>Ver resposta</summary>

Porque o `setup.sh` já fez a instalação no primeiro arranque, com o WP-CLI, e criou os dois utilizadores.
</details>

---

## 7. Docker: o básico

> Um Dockerfile por serviço, escrito pelo aluno. Imagens com o nome do serviço.

**7.1** Mostra os Dockerfiles e as imagens.

<details><summary>Ver resposta</summary>

```bash
ls srcs/requirements/*/Dockerfile
docker images
```

Três Dockerfiles e três imagens: `nginx`, `wordpress` e `mariadb`, com a tag `1.0`. Nenhuma foi descarregada já pronta. Só a base `debian:bookworm` vem do Docker Hub, e o subject permite.
</details>

**7.2** Explica um dos teus Dockerfiles, linha a linha.

<details><summary>Ver resposta</summary>

| Linha | O que faz |
|---|---|
| `FROM` | imagem de onde parto |
| `RUN` | corre um comando **durante o build** |
| `COPY` | copia um ficheiro do projeto para a imagem |
| `ARG` | valor recebido só no build (o domínio, no NGINX) |
| `WORKDIR` | pasta onde os comandos correm |
| `EXPOSE` | só informa qual é a porta, não a abre |
| `CMD` / `ENTRYPOINT` | o que corre **quando o contentor arranca** |
</details>

---

## 8. Rede do Docker

> A rede está no `docker-compose.yml` e aparece no Docker.

**8.1** Mostra a rede e quem está ligado a ela.

<details><summary>Ver resposta</summary>

```bash
docker network ls
docker network inspect inception_inception -f '{{range .Containers}}{{.Name}} {{end}}'
```

A rede é `inception_inception` (nome do projeto + nome da rede). O segundo comando mostra os três contentores.
</details>

**8.2** O que é uma docker network? Como falam os teus contentores entre si?

<details><summary>Ver resposta</summary>

É uma rede privada onde os contentores se encontram **pelo nome**.

Browser → `nginx:443` → `wordpress:9000` → `mariadb:3306`

De fora, só se entra pela porta 443 do NGINX.
</details>

---

## 9. NGINX com SSL/TLS

> O contentor existe, a porta 80 não responde e o TLS é 1.2 ou 1.3.

**9.1** Mostra que o contentor está a correr.

<details><summary>Ver resposta</summary>

```bash
docker compose -f srcs/docker-compose.yml ps
```

Os três têm de estar `Up`, e o `mariadb` com `healthy`.
</details>

**9.2** Demonstra que o TLS 1.2 e o 1.3 funcionam e que o 1.1 é recusado.

<details><summary>Ver resposta</summary>

```bash
openssl s_client -connect tfilipe-.42.fr:443 -tls1_2 </dev/null 2>/dev/null | grep "Cipher is"
openssl s_client -connect tfilipe-.42.fr:443 -tls1_3 </dev/null 2>/dev/null | grep "Cipher is"
curl -k --tls-max 1.1 https://tfilipe-.42.fr
```

Os dois primeiros mostram `New, TLSv1.2` e `New, TLSv1.3`. O último dá erro.
</details>

**9.3** Para que serve o TLS, e onde está configurado?

<details><summary>Ver resposta</summary>

Cifra a ligação entre o browser e o servidor. Está no `nginx.conf`, na linha `ssl_protocols TLSv1.2 TLSv1.3;`. O certificado é criado no `Dockerfile` do NGINX, com `openssl`.
</details>

---

## 10. WordPress com php-fpm e o seu volume

> Sem NGINX lá dentro. O volume guarda os dados em `/home/login/data/`.

**10.1** Mostra que o Dockerfile do WordPress não tem NGINX.

<details><summary>Ver resposta</summary>

```bash
grep -i nginx srcs/requirements/wordpress/Dockerfile
```

Não mostra nada.
</details>

**10.2** Mostra o volume e onde guarda os dados.

<details><summary>Ver resposta</summary>

```bash
docker volume ls
docker volume inspect inception_wp_data
```

Em `Options`, o `device` tem de ser `/home/tfilipe-/data/wordpress`.
</details>

**10.3** Faz um comentário no site com o utilizador normal (não o administrador).

<details><summary>Ver resposta</summary>

1. Entra em `https://tfilipe-.42.fr/wp-login.php` com o `WP_USER` (nome no `.env`, password em `secrets/credentials.txt`).
2. Abre o site, entra no artigo e escreve o comentário.

Se disser que o comentário está à espera de aprovação, é normal: aprova-o no painel, com o administrador, em **Comments**.
</details>

**10.4** Entra como administrador. Que regra tem o nome dele?

<details><summary>Ver resposta</summary>

`https://tfilipe-.42.fr/wp-admin`, com o `WP_ADMIN_USER`.

O nome não pode ter `admin` nem `Admin` em lado nenhum.
</details>

**10.5** Edita uma página no painel e mostra a alteração no site.

<details><summary>Ver resposta</summary>

**Pages** → abrir a página → mudar o texto → gravar → abrir a página no site e atualizar.

Não apagues esta alteração: vais precisar dela na secção 12.
</details>

**10.6** O que faz o php-fpm, e porque não está junto com o NGINX?

<details><summary>Ver resposta</summary>

Executa o código PHP do WordPress. O NGINX não sabe executar PHP, por isso passa-lhe os pedidos na porta 9000. Estão separados porque o subject pede **um serviço por contentor**.
</details>

---

## 11. MariaDB e o seu volume

> Sem NGINX lá dentro. O aluno explica como entrar na base de dados, e ela não pode estar vazia.

**11.1** Mostra que o Dockerfile não tem NGINX, e onde o volume guarda os dados.

<details><summary>Ver resposta</summary>

```bash
grep -i nginx srcs/requirements/mariadb/Dockerfile
docker volume inspect inception_db_data
```

O primeiro não mostra nada. No segundo, o `device` é `/home/tfilipe-/data/mariadb`.
</details>

**11.2** Entra na base de dados e explica o comando.

<details><summary>Ver resposta</summary>

```bash
docker exec -it mariadb mariadb -u root -p
```

- `docker exec -it mariadb`: corre um comando dentro do contentor `mariadb`
- `mariadb`: o programa que abre a base de dados
- `-u root`: o utilizador
- `-p`: pede a password, que está em `secrets/db_root_password.txt`
</details>

**11.3** Mostra que não está vazia, e encontra o teu comentário.

<details><summary>Ver resposta</summary>

```sql
SHOW DATABASES;
USE wordpress;
SHOW TABLES;
SELECT user_login FROM wp_users;
SELECT comment_author, comment_content FROM wp_comments;
EXIT;
```

`wordpress` é o nome que está em `MYSQL_DATABASE`, no `.env`.
</details>

**11.4** O WordPress entra na base de dados como root?

<details><summary>Ver resposta</summary>

Não. Usa o utilizador `MYSQL_USER`, com a password de `db_password.txt`, e só tem acesso à base de dados do WordPress. O root serve para administrar, e só entra de dentro do contentor.
</details>

---

## 12. Persistência

> Reiniciar a máquina virtual. Tudo tem de continuar lá.

**12.1** Reinicia a VM e mostra que o site, a página editada e o comentário continuam lá.

<details><summary>Ver resposta</summary>

```bash
sudo reboot
```

Depois de a VM voltar, entra na pasta do projeto:

```bash
docker compose -f srcs/docker-compose.yml ps
make
```

Os contentores costumam arrancar sozinhos, mas a folha pede para voltar a lançar o projeto. O `make` não apaga nada.

⚠️ **Nunca `make re` nem `make fclean` aqui**, porque apagam os dados.
</details>

**12.2** Porque é que os dados não se perderam?

<details><summary>Ver resposta</summary>

Porque não estão dentro dos contentores. Estão nos volumes, que guardam tudo em `/home/tfilipe-/data`, no disco da VM. No arranque, os scripts veem que já está instalado e não instalam outra vez.
</details>

---

## 13. Mudar a configuração

> O avaliador escolhe um serviço e uma porta livre. O aluno muda, reconstrói, e tudo tem de continuar a funcionar.

Faz um de cada vez. No fim de cada um, o site tem de abrir.

**13.1** Muda a porta do **NGINX** para 8443.

<details><summary>Ver resposta</summary>

1. `srcs/docker-compose.yml`: `"8443:443"` (fora : dentro)
2. Reconstruir:

```bash
make down && make
```

3. Dizer ao WordPress o endereço novo:

```bash
docker exec wordpress wp option update home https://tfilipe-.42.fr:8443 --allow-root
docker exec wordpress wp option update siteurl https://tfilipe-.42.fr:8443 --allow-root
```

4. Abrir `https://tfilipe-.42.fr:8443`

O passo 3 é preciso porque o WordPress guarda o próprio endereço na base de dados.

**Para voltar atrás:** põe `"443:443"`, `make down && make`, e repete o passo 3 sem `:8443`.
</details>

**13.2** Muda a porta do **WordPress** (php-fpm) para 9001.

<details><summary>Ver resposta</summary>

1. `srcs/requirements/wordpress/conf/www.conf`: `listen = 9001`
2. `srcs/requirements/nginx/conf/nginx.conf`: `fastcgi_pass wordpress:9001;`
3. `srcs/requirements/wordpress/Dockerfile`: `EXPOSE 9001`
4. `make down && make`

Mudam dois lados: quem **escuta** (php-fpm) e quem **liga** (NGINX). Se mudar só um, o site dá erro 502.
</details>

**13.3** Muda a porta da **MariaDB** para 3307.

<details><summary>Ver resposta</summary>

1. `srcs/requirements/mariadb/conf/50-server.cnf`: `port = 3307`
2. `srcs/requirements/wordpress/tools/setup.sh`: `--dbhost="mariadb:3307"`
3. `srcs/requirements/mariadb/Dockerfile`: `EXPOSE 3307`
4. `make down && make`, e esperar uns segundos

O conteúdo do site fica igual.
</details>

---

## 14. Bónus

Não fiz. Na folha, o bónus só conta se a parte obrigatória estiver perfeita.

---

## Resultado do ensaio

Data: ____________

| Secção | Sim / Com ajuda / Não | O que tenho de rever |
|---|---|---|
| 1. Preliminares ⛔ | | |
| 2. Instruções gerais ⛔ | | |
| 3. Explicar o projeto | | |
| 4. README ⛔ | | |
| 5. Documentação ⛔ | | |
| 6. Configuração simples | | |
| 7. Docker: o básico | | |
| 8. Rede do Docker | | |
| 9. NGINX com SSL/TLS | | |
| 10. WordPress e volume | | |
| 11. MariaDB e volume | | |
| 12. Persistência | | |
| 13. Mudar a configuração | | |

**Estou pronto quando** todas as secções tiverem "Sim", sem abrir nenhuma resposta.
