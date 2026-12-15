FROM debian:bookworm

RUN apt-get update && \
    apt-get install -y --no-install-recommends nginx openssl && \
    rm -rf /var/lib/apt/lists/*

ARG DOMAIN_NAME
RUN rm -f /etc/nginx/sites-enabled/default

RUN mkdir -p /etc/nginx/ssl && \
    openssl req -x509 -nodes -days 365 -newkey rsa:2048 \
        -keyout /etc/nginx/ssl/inception.key \
        -out /etc/nginx/ssl/inception.crt \
        -subj "/CN=${DOMAIN_NAME}"


COPY conf/nginx.conf /etc/nginx/conf.d/wordpress.conf

EXPOSE 443
CMD ["nginx", "-g", "daemon off;"]
