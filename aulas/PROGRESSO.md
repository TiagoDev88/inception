# Progresso das aulas de Inception

Atualizar no fim de cada aula: resumo curto do que o aluno aprendeu e as respostas às perguntas.
Cada aula faz-se numa sessão própria. Quem começa uma sessão lê este ficheiro primeiro.

## Estado atual

- Subject (v5.4) e folha de avaliação lidos. aulas/avaliacao.txt criado a partir do texto colado. Para ler o subject em texto: `pdftotext -layout aulas/subject.pdf <destino>` (poppler já instalado).
- Aulas 1 a 9 CONCLUÍDAS (documentação escrita; as 3 perguntas finais da Aula 9 ficaram por responder). Próxima: Aula 10 (ensaio da defesa), marcada para 16 dez.
- Pastas de treino em ~/inception-aulas/treino/ (fora do inception/, não é Git), uma por aula com o tema no nome: aula1-imagens-cache-comandos/ e aula2-volumes/. A da Aula 3 será aula3-redes/.

## Trabalho feito na escola (11 dez, visto em casa a 14 dez)

Na escola, o aluno avançou fora das aulas e fez push para o GitHub (github.com/TiagoDev88/inception, branch main, 8 commits). O inception/ de casa ainda não tem esses commits (só foi feito `git fetch`, falta o aluno fazer o pull).
- Estrutura completa de pastas, .gitignore (secrets/*.txt e srcs/.env), srcs/.env.example, secrets/*.txt.example.
- MariaDB completa: Dockerfile, conf/50-server.cnf, tools/init.sh (bootstrap + exec mariadbd). Rever na Aula 5 para garantir que sabe explicar cada linha.
- WordPress e NGINX: Dockerfiles vazios. Makefile, compose, README, USER_DOC, DEV_DOC vazios.
- Pasta study/ (apontamentos) e inception.pdf DENTRO do repositório: contra a regra do curso. Têm de sair antes da entrega (mover os apontamentos para aulas/). O study/README.md sugere `docker system prune -a`: nunca em casa.
- Criado aulas/CHECKLIST-AVALIACAO.md (perguntas da defesa com pontos-chave escondidos, verificações do avaliador, coisas que dão 0). Usar no fim de cada aula para o aluno se autoavaliar.
- Criado também aulas/FOLHA-AVALIACAO-PASSO-A-PASSO.md: o mesmo conteúdo, mas pela ordem exata da folha (secções 1 a 14), com "O avaliador faz / Eu tenho de / Perguntas". O aluno pediu esta versão. Serve para o ensaio da defesa (Aula 10).
- 14 dez, em casa: o aluno fez o `git pull` (o main local está ligado ao origin/main) e fez a autoavaliação da secção A2: 5 `[x]` e 2 `[~]` (RUN/CMD/ENTRYPOINT e PID 1). Explicados os dois: ENTRYPOINT = máquina de café, CMD = botão por defeito; percebeu que no `docker run` o CMD é substituído e o ENTRYPOINT recebe argumentos. PID 1 = o primeiro empregado da loja; percebeu que sem `exec` o init.sh fica como PID 1 e recebe o stop; perguntou porquê (explicado: fork, só o PID 1 recebe o SIGTERM, o bash não o passa aos filhos, SIGKILL ao fim de 10 s). Na Aula 5, mostrar isto ao vivo com `docker exec mariadb ps`.
- Comparou o init.sh de um amigo com o seu (o do amigo funciona, mas não tem `set -e` nem acentos graves, usa nomes antigos mysqld/mysql_install_db e `> /dev/null`, e corre o SQL em todos os arranques). Percebeu porque é que o `IF NOT EXISTS` evita erros no segundo arranque. Boa ideia do amigo para a Aula 5: `chown -R mysql:mysql /var/lib/mysql`. Avisado: comparar, nunca copiar.

## Um só repositório (decidido na Aula 4, 14 dez)

O aluno preferiu um só repositório: aulas/ e treino/ passam para dentro do inception/ (ao lado de study/). Substitui o que está escrito acima sobre as aulas ficarem fora dele. Em casa o repositório é ~/inception-aulas/inception. Na entrega, só o projeto é copiado para o repositório da intra, com histórico limpo.

## Plano

| Aula | Tema | Estado |
|------|------|--------|
| 1 | Imagem vs contentor, Dockerfile, camadas, tags, PID 1, comandos do dia a dia | Concluída |
| 2 | Volumes (named volume, bind mount, /home/tfilipe-/data) | Concluída |
| 3 | Redes | Concluída |
| 4 | docker compose | Concluída |
| 5 | MariaDB | Concluída |
| 6 | WordPress + php-fpm | Concluída |
| 7 | NGINX com TLS | Concluída |
| 8 | Makefile, .gitignore, .env e secrets | Concluída |
| 9 | README.md, USER_DOC.md, DEV_DOC.md (inglês) | Concluída |
| 10 | Ensaio da defesa (incluindo mudar a porta de um serviço) | Por começar |
| Final | Guia completo para replicar tudo na VM da escola | Por começar |

## Registo das aulas

### Aula 1 (concluída)

Visão geral do projeto já dada (NGINX 443 -> WordPress+php-fpm 9000 -> MariaDB 3306, 2 named volumes em /home/tfilipe-/data, 1 rede, restart em crash).

**Já ensinado e percebido pelo aluno:**
- Imagem = o computador montado e desligado (resultado do Dockerfile, não muda). Contentor = o computador ligado a trabalhar. Da mesma imagem ligam-se vários contentores. O aluno usa a comparação do computador (e não da caixa) e funciona bem.
- Confusão que já foi resolvida: `RUN` (instrução do Dockerfile, corre no build, fica gravado na imagem) vs `docker run` (comando do terminal, o botão ON). `CMD` corre no arranque, é um post-it na imagem: não cria camada (0B no docker history).
- PID 1: o contentor vive enquanto o PID 1 viver. Daemon = programa que vai para segundo plano (o processo inicial cria uma cópia nos bastidores e termina). Por isso nginx com `daemon on` fecha o contentor logo. `daemon off` torna o nginx o PID 1. Truque do `tail -f`: mascara o crash e o restart nunca dispara. O Docker reinicia o contentor (não faz reboot) e só se houver `restart:` no compose.
- Sem comando, `docker run debian:bookworm` usa o CMD da imagem (`bash`), que sai logo sem terminal. Com `-it` fica vivo até `exit`. Ligação à regra: bash solto proibido na avaliação.
- O que se escreve no fim do `docker run` substitui o CMD da imagem.
- Daemon NÃO é uma dependência (o aluno perguntou): é um tipo de programa.
- `debian:bookworm` vem do Docker Hub, é a única imagem pronta permitida (subject exclui Alpine/Debian da proibição). O Dockerfile é do aluno, a imagem base não.

**Exercícios feitos em treino/aula1:**
- docker run teste1 (echo, saiu logo) e teste2 (sleep 30, ficou Up e depois Exited). Aluno descreveu os estados corretamente. Falta apagar: `docker rm teste1 teste2` (pelo nome, nunca prune).
- Dockerfile de treino (3 linhas: FROM debian:bookworm, RUN echo "escrito durante o build" > /nota.txt, CMD ["cat", "/nota.txt"]) construído como `treino-aula1:1.0`. docker history percebido (FROM 133MB, RUN 8.19kB, CMD 0B).
- Provou que o `RUN` corre só no build: a data do /nota.txt não muda entre runs. Respondeu certo ("usa o que foi criado no build").

**Segunda sessão (fecho da Aula 1):**
- Cache e camadas: viu o `CACHED`, perguntou o que acontece ao trocar a ordem dos `RUN` (explicado: a cache depende da linha e do que está por baixo). Percebeu que o passo lento (instalar o NGINX) fica em cima e a configuração em baixo.
- Tags: percebeu que sem tag o Docker põe `latest`, que a `latest` não muda sozinha e que `FROM debian` sem tag viola a regra.
- Comandos: praticou `run -d`, `logs`, `exec -it`, `stop`, `rm`, `rm -f`. Percebeu que `exit` de um `exec` não pára o contentor e que apagar o contentor não apaga a imagem. Explicado que a imagem treino-aula1 também tem Debian (e `sh`) e que os logs são guardados pelo Docker.
- `daemon off`: precisou de outra explicação (segurança da loja, experiência `sh -c 'sleep 600 &'` vs sem `&`). Esclarecido que não é uma instrução do Dockerfile, é uma opção do NGINX; php-fpm usa `-F`; mysqld já fica à frente. Distinguidos `daemon off`, `docker run -d` e o Docker daemon.

**Respostas às perguntas finais:**
1. RUN vs CMD: certo (RUN no docker build, CMD no arranque do contentor).
2. NGINX fecha logo: certo (ver PID 1 e daemon off, investigar com docker logs).
3. `tail -f`: certo (o tail fica como PID 1 e o contentor nunca vai abaixo mesmo que o nginx falhe).
4. Cache: parcial (disse que depende de onde mudou a linha; foi preciso completar a ordem das linhas).
- Extra: MariaDB não precisa de daemon off porque já fica à frente (certo). Perante um programa desconhecido que fecha o contentor, procurar se vai para segundo plano e como o manter à frente (certo). Na fala trocou o sentido uma vez: no NGINX e no php-fpm especifica-se para NÃO irem para as traseiras.

**A rever no início da Aula 2 (rápido):** ordem das linhas e cache; o sentido de `daemon off`.

**Limpeza por confirmar (pelo nome, nunca prune):** contentores teste1, teste2, teste5, teste6 e a imagem treino-aula1:latest, se ainda existirem.

### Aula 2 (concluída)

**Aquecimento já feito, as 3 respostas certas:**
1. Cache: o que é lento e muda pouco (instalar o NGINX) fica em cima, e só se refaz da linha mudada para baixo.
2. `daemon off`: manda o NGINX ficar à frente; sem isso vai para trás e o contentor acaba.
3. Dados num contentor sem volume: ficam dentro do contentor e perdem-se ao eliminá-lo.

**Ideia já explicada:** cada contentor tem um disco próprio por cima da imagem; `stop` é desligar (o disco fica), `rm` é deitar o computador ao lixo.

**Experiências feitas pelo aluno (contentor `caderno`):**
- `stop`/`start` mantém o ficheiro; `rm` e `run` novo (mesmo nome e imagem) perde-o.
- Volume `treino-pen` em `/dados`: `/dados/a.txt` sobreviveu ao `rm`, `/tmp/b.txt` não. Viu com `sudo ls` a pasta `_data` em /var/lib/docker/volumes.
- Volume `treino-gaveta` (driver local, type=none, o=bind, device=/home/tfilipe-/data/treino-aula2): viu o `device` no inspect e o `c.txt` na gaveta. `docker volume rm` não apagou a pasta.
- Bind mount da mesma pasta: mesmo ficheiro, nenhum volume novo em `docker volume ls`.

**Dúvidas que teve (e foram explicadas):** `-it` vs `-ai` (descobriu sozinho que `-a` sem `-i` parece bloqueado); para que serve `-v`; `run` (cria e liga) vs `start`; onde é criado o `/dados`; assustou-se com o `volume create` comprido (não precisa de o decorar, na avaliação usam-se `volume ls` e `volume inspect`; tem de saber explicar).

**Respostas às perguntas finais (por voz):**
1. stop vs rm: certo, incluindo que o volume mantém os ficheiros noutro contentor.
2. Provar ao avaliador: parcial (disse `ls` na pasta). Faltava `docker volume ls` e `docker volume inspect <nome>`, procurar o `device` com /home/tfilipe-/data.
3. Named volume vs bind mount: parcial (nome vs caminho, e que o subject exige named volume). Faltava: o named volume fica registado no Docker, o bind mount não é um volume.
4. fclean sem apagar a pasta: certo (a MariaDB encontra os dados e não cria de novo). Completado: as passwords antigas continuam a valer.

**A rever no início da Aula 3 (rápido):** `volume inspect` e o que procurar; named volume vs bind mount.

**Limpeza por confirmar (pelo nome, nunca prune):** volume `treino-pen` e pasta /home/tfilipe-/data/treino-aula2. O contentor `caderno` e os contentores teste* já não existem. As pastas data/mariadb e data/wordpress são do projeto, não apagar.

**Por fazer:** autoavaliação da secção A3 (Volumes) de aulas/CHECKLIST-AVALIACAO.md.

### Aula 3 (concluída, 14 dez)

**Revisão inicial de volumes:** certa no essencial (`volume ls`, `volume inspect`, nome vs caminho). Completado: procurar o `device` em `Options` (não o `Mountpoint`); o named volume fica registado no Docker e é o que o subject exige.

**Ensinado e experimentado (pasta aula3-redes/):**
- Rede = router de casa; DNS = lista de contactos; o IP pode mudar, o nome não.
- Criou `treino-rede` (driver bridge); `getent hosts alfa` deu o IP. Na `bridge` por defeito não há DNS por nomes.
- Portas: dentro da rede não é preciso publicar. Com um NGINX de treino (Dockerfile escrito por ele) viu: `curl http://web` de um contentor dá 200; do terminal, sem `-p`, erro 7 (e erro 6 pelo nome, teste que fez sozinho); com `-p 8080:80` publicou a porta (fora : dentro).
- `--network host` (só treino) e `links:`/`--link` proibidos; linha `networks` obrigatória no compose.
- Treino arrumado: contentor web, treino-rede e imagem treino-web apagados (o Dockerfile ficou na pasta).

**Dificuldades e como se resolveram:**
- Escreveu `443:80` para o projeto: a direita é onde o programa atende, logo `443:443`.
- `host`: pensou que o `host` do `docker network ls` era outra coisa que não a "host network". São a mesma. Ajudou a comparação do hóspede sem quarto próprio e o facto de dois NGINX em `host` não poderem usar ambos a 80.
- `localhost`: ajudou "localhost = aqui, muda conforme quem o diz" e separar o quem (nome) da porta.

**Respostas às perguntas finais (por voz):**
1. O que é uma docker network: certo mas curto (rede privada). Para a defesa, juntar: falam entre si pelo nome.
2. Docker network vs host network: parcial à primeira; certo depois de nova explicação.
3. Caminho do pedido: certo na ordem (443, nginx, wordpress, mariadb); faltou `wordpress:9000` e disse 3386 em vez de 3306 (pode ser da voz).
4. `localhost`: confuso à primeira; depois certo (localhost é o próprio WordPress, escreve-se `mariadb` e o DNS converte para IP).

**A rever no início da Aula 4 (rápido):** os três nomes e portas (nginx 443, wordpress:9000, mariadb:3306) e a diferença docker network vs host network.

**Por fazer:** autoavaliação das secções A3 (Volumes) e A4 (Redes) de aulas/CHECKLIST-AVALIACAO.md.

**Notas pedagógicas sobre o aluno:**
- Quer aprender Docker a sério, mas com foco no que o projeto e a avaliação pedem.
- Responde por voz (a transcrição pode trocar palavras, interpreta com cuidado e confirma).
- Troca facilmente RUN/docker run e "escrever" vs "mostrar". Usa verbos precisos.
- Gosta de ver o porquê com experiências curtas e comparações do dia a dia (computador).
- Quando algo não está claro, pergunta logo. Parar e explicar de outra forma.

### Aula 4 (concluída, 14 dez)

**Revisão inicial:** nginx 443 e mariadb 3306 certos; faltava wordpress:9000. Docker network vs host network certo. Autoavaliação feita: A4 toda `[x]`, A3 (volumes) toda `[~]`.

**Ensinado e experimentado (treino/aula4-compose/, o aluno escreveu o ficheiro e correu tudo):**
- Compose = folha com a sala toda e um montador. Dockerfile constrói uma imagem, compose põe os contentores a trabalhar juntos.
- `services`, `build`, `image` com tag, `ports`, `networks` (rede própria, aparece como `aula4-compose_rede`), `volumes` com `driver_opts` para /home/tfilipe-/data/treino-aula4, `restart: unless-stopped`, `depends_on`, `.env` com `${PORTA}` e `env_file`.
- `up -d --build`, `ps`, `logs`, `exec`, `config`, `down`.
- Viu `device` em `Options` no `volume inspect` (respondeu certo). Provou que a página sobrevive a `down` e `up`. Com `kill 1` viu o RestartCount passar a 1.
- Matou-se a dúvida `docker ps` vs `docker compose ps`, e o que faz `exec web env`.
- VM vs contentor e estrutura de pastas (perguntas da folha, A1).

**Respostas finais (por voz):**
1. Como funciona o compose: certo (chama os Dockerfiles, cria a rede, arranca por ordem). Corrigido: `depends_on` só garante a ordem de arranque, não que o serviço está pronto, e uma falha posterior não trava os outros.
2. Com vs sem compose: não sabia à primeira; certo depois de ver o `docker run` gigante equivalente.
3. `down`/`up`: certo que os dados ficam; pensava que o `down` só desligava. Certo depois (stop pára, down apaga o contentor).
4. Sem `networks`: certo que dá problema; corrigido o motivo (a folha exige; a rede automática do compose também resolve nomes, a que não resolve é a `bridge` do docker run).
- VM vs contentor: certo; afinado que kernel não é o sistema operativo todo.
- Perguntou por arquitetura: está certo que se escolhe no build (`--platform`); explicado que no projeto não é preciso.

**A rever no início da Aula 5 (rápido):** `stop` vs `down`; com vs sem compose.

**Limpeza por confirmar (pelo nome, nunca prune):** em treino/aula4-compose correr `docker compose down`; depois volume `aula4-compose_gaveta`, pasta /home/tfilipe-/data/treino-aula4 e imagem `treino-web:1.0`.

**Outras decisões desta sessão:** um só repositório.

### Aula 5 (concluída, 15 dez)

**Revisão inicial:** `stop` vs `down` e com vs sem compose, certas. Dúvida: o compose constrói a imagem? (sim, com `build:`; usar `--build` depois de mudar ficheiros).

**Ensinado e percebido:**
- Dockerfile linha a linha: catálogo do apt, limpar na mesma camada (respondeu certo), `ENTRYPOINT`, `EXPOSE` só informa.
- `init.sh`: `set -e`, secrets, `if`, `bootstrap`, `exec`. Disse que não sabe bem SQL (não precisa de decorar, ver aulas/MARIADB.md).
- `.env` vs `secrets/`: confundiu-se várias vezes; rever.

**Alteração ao init.sh (escrita pelo aluno):** o `fi` passou para logo a seguir ao `mariadb-install-db` (o SQL corre em todos os arranques), acrescentou o `ALTER USER` do utilizador do WordPress e trocou o comentário do `if`. A pedido dele, como exceção, o professor arrumou o cabeçalho, um comentário e a indentação.

**Testado em casa:** imagem `mariadb:1.0`, contentor à mão com secrets por `-v` e volume `treino-aula5-db`. `ps aux` mostrou `mariadbd` como PID 1 (utilizador mysql). Viu `wordpress` e `wpuser@%`. Mudou o secret, fez `docker restart` e voltou a entrar como `wpuser` (não confirmou se testou a password antiga).

**Por verificar:** entrar como root sem password (deve recusar); se um erro no SQL em `bootstrap` faz mesmo parar o script; arranque com volume vazio através do compose.

**Respostas finais (por voz):**
1. Porquê `exec`: certo (a MariaDB fica PID 1). Antes acertou que sem `exec` o PID 1 era o init.sh e o stop demorava.
2. Segundo arranque: certo (só salta a criação das tabelas). Não percebia o `bootstrap`; explicado.
3. Mostrar a base de dados: parcial (`docker exec`, `SHOW DATABASES`; faltava o comando completo e não sabia se root ou wpuser).
4. Passwords: certo (secrets, para não ficarem expostas). Perguntou se email e utilizador não são sensíveis: ficam no `.env`, que também não vai para o Git.

**A rever no início da Aula 6 (rápido):** `.env` vs `secrets/`; o comando para entrar na base de dados.

**Limpeza por confirmar (pelo nome, nunca prune):** contentor `mariadb` e volume `treino-aula5-db`. Os `secrets/db_*.txt` de teste existem em casa (fora do Git); `srcs/.env` ainda não.

### Aula 6 (concluída, 15 dez, na VM da escola)

**Revisão inicial:** `.env` vs `secrets/` certa. O comando para entrar na base de dados foi dado outra vez (não respondeu). Caminho do pedido e as três portas (443, 9000, 3306): certo à primeira.

**Escrito pelo aluno e revisto:** `www.conf`, `setup.sh`, `Dockerfile` e `.dockerignore` do WordPress, `srcs/.env` e `secrets/credentials.txt`. O `srcs/docker-compose.yml` (MariaDB e WordPress) foi dado completo pelo professor, a pedido dele: rever linha a linha.

**Erros que apanhou no Dockerfile:** `ENTRYPOINT[` sem espaço, faltava o `WORKDIR` e o `chmod +x` do `setup.sh`, e um `\` a mais no fim de um `RUN`.

**Testado na VM:** `mariadb` healthy e `wordpress` ligado, WordPress instalado com 2 utilizadores, PID 1 certo nos dois, root sem password recusado. Depois de `down` e `up`, os dados ficaram e o `setup.sh` saltou a instalação (logs vazios).

**Dúvidas que teve:** de onde vêm o `www.conf` e os scripts (fontes guardadas em study/02 e study/03); se pode escolher outras portas; se o `healthcheck` é obrigatório (não é) e a diferença para o `depends_on`; nome do volume vs nome da pasta.

**Respostas finais:**
1. Porquê WordPress e php-fpm juntos e o NGINX à parte: parcial. Disse que o php-fpm faz parte do WordPress; corrigido: é um programa separado que executa o PHP do WordPress.
2. Como sabe que a MariaDB está pronta: certo (`healthcheck`); faltou o `depends_on` com `service_healthy`.
3. Sem o `-F`: certo (vai para segundo plano); faltou dizer que o contentor pára.

**A rever no início da Aula 7 (rápido):** o que é o php-fpm e o que é o WordPress; uma porta tem dois lados (mudar a 9000 obriga a mexer no `www.conf` e no `nginx.conf`); o comando para entrar na base de dados.

### Aula 7 (concluída, 15 dez, na VM da escola)

**Escrito pelo aluno e revisto:** `nginx.conf`, `Dockerfile` e `.dockerignore` do NGINX, e o serviço `nginx` no compose. Erro apanhado: faltava instalar o `openssl`.

**Percebido:** `http://` é recusado porque não há nada na porta 80 (certo à primeira). Mudar a porta do php-fpm obriga a mexer no `www.conf` e no `nginx.conf` (certo, depois de ter falhado antes do NGINX).

**Comparou com as versões de dois colegas:** certificado no build ou no arranque, ambos servem. Ficou com a sua (build, sem script).

**Testado na VM:** site, login, post e CSS com código 200; porta 80 recusada; TLSv1.1 recusado, 1.2 e 1.3 aceites; só a 443 publicada; PID 1 certo nos três.

**Por confirmar pelo aluno:** abrir o site no Firefox da VM, entrar como administrador, editar uma página, comentar com o outro utilizador.

**Respostas finais:**
1. Porque há aviso no browser se está cifrado: não sabia. Explicado: cifrar e provar a identidade são coisas diferentes; o certificado é assinado por nós e não por uma entidade reconhecida.
2. Imagem vs `.php`: certo (o NGINX entrega a imagem e o CSS, o PHP vai para o php-fpm).
3. Porque só o NGINX tem `ports:`: certo (é o único exposto para fora da rede Docker).

**A rever no início da Aula 8 (rápido):** certificado autoassinado e o aviso do browser.

### Aula 8 (concluída, 15 dez, na VM da escola)

**Escrito pelo aluno e revisto:** `Makefile` com `all`, `up`, `down`, `clean`, `fclean`, `re` e `.PHONY`. O `.env` e os secrets ficaram feitos na Aula 6.

**Ligação ao que já sabia:** comparou com o Makefile do webserv. `up` e `down` são nomes escolhidos por nós, como o `val` e o `test` dele; a cache do Docker faz o papel dos `.o`.

**Testado na VM:** `make`, `make down` e `make re`. O `re` apagou os dados e o WordPress reinstalou-se sozinho. O aluno viu o site no Firefox, entrou como administrador e editou uma página.

**Respostas:**
1. Porque o `fclean` precisa de `sudo`: certo (os ficheiros foram criados pelo contentor).
2. Depois de um `make clean`, o `setup.sh` reinstala o WordPress: trocou o `clean` com o `fclean`. Corrigido: o `clean` não apaga `~/data`, por isso o `if` é saltado; só o `fclean` apaga os dados.
3. Perguntou se a password pode conter `admin`: pode, a regra é só para o nome do administrador.

**A rever no início da Aula 9 (rápido):** diferença entre `down`, `clean` e `fclean`.

**A treinar na Aula 10:** `git clone` numa pasta nova, criar o `.env` e os secrets a partir dos `.example`, e `make`.

### Aula 9 (concluída, 15 dez, na VM da escola)

**Escrito pelo professor, a pedido do aluno (exceção):** `README.md`, `USER_DOC.md` e `DEV_DOC.md`, em inglês. A descrição e as quatro comparações do README partem das respostas do aluno. Os três estão no GitHub. O aluno tem de os ler e saber explicar cada frase.

**Percebido:** perguntou se o `USER_DOC` não devia ser diferente do `DEV_DOC`. Tinha razão: a mudança das passwords da base de dados era técnica demais e passou para o `DEV_DOC`.

**Testado na VM:** nomes dos volumes e da rede, pastas dos dados, `nginx -t` e `docker ps`. O comando `wp config set` foi testado só numa cópia do `wp-config.php`.

**Perguntas finais, por responder (começar a Aula 10 por aqui):**
1. Porque é que mudar o `credentials.txt` não muda a password do WordPress, mas mudar o `db_root_password.txt` muda a do root da MariaDB?
2. Depois de `make clean`, os volumes do Docker desaparecem. Porque é que o site volta igual com `make`?
3. Se mudares só o `db_password.txt` e reiniciares, o que deixa de funcionar e porquê?

**Por fazer antes da entrega:**
- Mudar a password da base de dados: apareceu no ecrã num teste do professor. Seguir o `DEV_DOC.md`, o que testa também o comando a sério.
- Confirmar a secção "AI usage" do README, sobretudo a frase "studied line by line", e abrir os 6 links de Resources.
