ARG NGINX_VERSION=1.28.0
ARG ALPINE_VERSION=3.21

FROM nginxinc/nginx-unprivileged:$NGINX_VERSION-alpine$ALPINE_VERSION-slim AS builder

ARG HEADERS_MORE_VERSION=v0.39

USER root

RUN apk add --no-cache --virtual .build-deps \
    gcc \
    libc-dev \
    make \
    openssl-dev \
    pcre2-dev \
    zlib-dev \
    linux-headers \
    bash \
    alpine-sdk \
    findutils \
    curl && \
    cd /tmp && \
    git clone --depth 1 -b "$HEADERS_MORE_VERSION" --single-branch https://github.com/openresty/headers-more-nginx-module.git && \
    cd /tmp/headers-more-nginx-module && \
    git submodule update --init && \
    cd /tmp && \
    wget -O - "https://nginx.org/download/nginx-$NGINX_VERSION.tar.gz" | tar xzvf - && \
    mv "/tmp/nginx-$NGINX_VERSION" /tmp/nginx && \
    cd /tmp/nginx && \
    ./configure --with-compat --add-dynamic-module=/tmp/headers-more-nginx-module && \
    make modules



FROM nginxinc/nginx-unprivileged:$NGINX_VERSION-alpine$ALPINE_VERSION-slim AS runner

COPY --from=builder /tmp/nginx/objs/ngx_http_headers_more_filter_module.so /usr/lib/nginx/modules

ARG UID=101

USER root

RUN chmod -R 644 \
    /usr/lib/nginx/modules/ngx_http_headers_more_filter_module.so \
    && sed -i '1iload_module \/usr\/lib\/nginx\/modules\/ngx_http_headers_more_filter_module.so;' /etc/nginx/nginx.conf

USER $UID