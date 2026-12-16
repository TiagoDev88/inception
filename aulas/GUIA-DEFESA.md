# Guia rápido para a defesa

Só a parte obrigatória. Correr tudo na raiz do clone. Este ficheiro **não vai** para o repositório da intra.

## 1. Antes do avaliador

```bash
cd ~/inception && make fclean      # apaga o site e os dados antigos
ls ~/inception-config              # .env e os três .txt têm de estar aqui
```

## 2. Arrancar no clone

```bash
cp ~/inception-config/.env srcs/
cp ~/inception-config/*.txt secrets/
make
docker logs -f wordpress           # esperar por "Created user 2", sair com Ctrl+C
```

## 3. Mostrar que funciona

| O que mostrar | Comando | Resultado certo |
|---|---|---|
| Contentores | `docker compose -f srcs/docker-compose.yml ps` | três `Up`, mariadb `healthy` |
| Debian usado | `docker exec nginx cat /etc/os-release` | `bookworm` |
| PID 1 | `docker exec nginx cat /proc/1/comm` | `nginx` (nos outros: `php-fpm8.2`, `mariadbd`) |
| HTTP fechado | `curl http://tfilipe-.42.fr` | falha |
| HTTPS | `curl -k https://tfilipe-.42.fr` | HTML do site |
| TLS 1.1 recusado | `curl -k --tls-max 1.1 https://tfilipe-.42.fr` | erro |
| TLS 1.2 | `openssl s_client -connect tfilipe-.42.fr:443 -tls1_2 </dev/null 2>/dev/null \| grep "Cipher is"` | `New, TLSv1.2, ...` |
| TLS 1.3 | o mesmo com `-tls1_3` | `New, TLSv1.3, ...` |
| Volumes | `docker volume inspect inception_db_data inception_wp_data` | `device` em `/home/tfilipe-/data/` |
| Rede | `docker network ls` | `inception_inception` |
| Quem está na rede | `docker network inspect inception_inception -f '{{range .Containers}}{{.Name}} {{end}}'` | os três nomes |

## 4. Base de dados

```bash
docker exec -it mariadb mariadb -u root -p      # password: secrets/db_root_password.txt
```
```sql
SHOW DATABASES;
USE wordpress;
SHOW TABLES;
SELECT user_login FROM wp_users;
SELECT comment_author, comment_content FROM wp_comments;
EXIT;
```

## 5. Persistência

Editar uma página e fazer um comentário, `sudo reboot`, voltar a abrir o site. Se os contentores não estiverem ligados: `make`.
**Nunca `make re` nem `make fclean` aqui.**

## 6. Mudar uma porta (testado a 16 dez numa cópia)

Os exemplos usam 8443, 9001 e 3307. Depois de editar, sempre `make down && make`.

### NGINX (443 para 8443)

1. `srcs/docker-compose.yml`: `"8443:443"` (fora : dentro)
2. `make down && make`
3. Dizer ao WordPress o endereço novo:
   ```bash
   docker exec wordpress wp option update home https://tfilipe-.42.fr:8443 --allow-root
   docker exec wordpress wp option update siteurl https://tfilipe-.42.fr:8443 --allow-root
   ```
4. Abrir `https://tfilipe-.42.fr:8443`

Porquê: o WordPress guarda o próprio endereço na base de dados. Sem o passo 3, os links vão para a 443. A linha `fastcgi_param HTTP_HOST $http_host;` do `nginx.conf` diz ao WordPress a porta que o visitante usou; sem ela, redirecionava sem parar.

### WordPress (9000 para 9001)

1. `www.conf`: `listen = 9001`
2. `nginx.conf`: `fastcgi_pass wordpress:9001;`
3. `Dockerfile` do WordPress: `EXPOSE 9001` (só informa)
4. `make down && make`

### MariaDB (3306 para 3307)

1. `50-server.cnf`: `port = 3307`
2. `setup.sh`: `--dbhost="mariadb:3307"`
3. `Dockerfile` da MariaDB: `EXPOSE 3307` (só informa)
4. `make down && make` e esperar uns segundos: como o WordPress não consegue ligar-se à porta antiga, o `setup.sh` cria o `wp-config.php` de novo. O conteúdo do site fica.

## 7. Se algo falhar

`docker ps -a`, depois `docker logs <contentor>`. Na primeira instalação, confirmar emails e nomes no `srcs/.env`.
