COMPOSE  = docker compose -f srcs/docker-compose.yml
DATA_DIR = /home/tfilipe-/data

all: up

up:
	mkdir -p $(DATA_DIR)/mariadb $(DATA_DIR)/wordpress
	$(COMPOSE) up -d --build

down:
	$(COMPOSE) down

clean:
	$(COMPOSE) down --rmi all --volumes

fclean: clean
	sudo rm -rf $(DATA_DIR)

re: fclean all

.PHONY: clean re fclean down up all