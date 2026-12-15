# Mapa do Inception: onde estive, onde estou, para onde vou

Este é o primeiro ficheiro a abrir. Atualiza-se no fim de cada aula.

## Onde estou

**Aula 9 (documentação) concluída: a parte obrigatória está toda escrita.** A seguir: Aula 10 (ensaio da defesa).
**Próximo passo:** responder às 3 perguntas da Aula 9 (no fim do [PROGRESSO](PROGRESSO.md)), mudar a password da base de dados e ensaiar com a [folha passo a passo](FOLHA-AVALIACAO-PASSO-A-PASSO.md).

## O caminho

Estados: ✅ feito · 👉 estou aqui · ⬜ por fazer

| Estado | Aula | Tema | Apontamento para rever | Checklist | Código no projeto |
|---|---|---|---|---|---|
| ✅ | 1 | Imagens, Dockerfile, PID 1 | [01](../study/01-docker-basico.md) | A1, A2 | (só treino) |
| ✅ | 2 | Volumes | [05, volumes](../study/05-docker-compose.md) | A3 (3 pontos ainda `[~]`) | (só treino) |
| ✅ | 3 | Redes | [05, rede](../study/05-docker-compose.md) | A4 | (só treino) |
| ✅ | 4 | docker compose | [05](../study/05-docker-compose.md) | A1 | feito, com os três serviços |
| ✅ | 5 | MariaDB | [MARIADB.md](MARIADB.md) | A6 (2 pontos `[~]`) | feita e ligada no compose |
| ✅ | 6 | WordPress + php-fpm | [03](../study/03-wordpress.md) | A6 | feito e testado na VM |
| ✅ | 7 | NGINX com TLS | [04](../study/04-nginx.md) | A5, A6 | feito e testado na VM |
| ✅ | 8 | Makefile, `.env`, secrets | [06](../study/06-makefile.md) | A5, A7 | feito e testado na VM |
| ✅ | 9 | README, USER_DOC, DEV_DOC | [07](../study/07-documentacao.md) | Parte B | escritos, por rever pelo aluno |
| 👉 | 10 | Ensaio da defesa | [08](../study/08-testes-avaliacao.md) | tudo | |
| ⬜ | Final | Guia para a VM da escola | | | |

## Para começar e acabar


## Para que serve cada ficheiro

| Ficheiro | Para quê |
|---|---|
| `aulas/MAPA.md` | ver num minuto onde estou |
| `aulas/COMANDOS.md` | que comando usar, para que serve e como |
| `aulas/PROGRESSO.md` | detalhe de cada aula: o que percebi, dúvidas e respostas |
| `study/` | apontamentos por tema, para rever |
| `aulas/CHECKLIST-AVALIACAO.md` | testar-me com as perguntas da defesa |
| `aulas/FOLHA-AVALIACAO-PASSO-A-PASSO.md` | ensaiar pela ordem da folha |

## Avisos

- Os apontamentos têm soluções completas: no projeto, só escrevo o que sei explicar.
- Em casa **nunca** correr `docker system prune -a` (aparece no `study/README.md`): há volumes `juno_*` de outro projeto.
