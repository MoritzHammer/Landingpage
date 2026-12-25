FROM alpine:3.20 AS build
# Das Bauhaus-Kit-Theme braucht Hugo ab 0.124.
ARG HUGO_VERSION=0.140.2
RUN apk add --no-cache curl \
 && case "$(uname -m)" in x86_64) A=amd64;; aarch64) A=arm64;; esac \
 && curl -fsSL "https://github.com/gohugoio/hugo/releases/download/v${HUGO_VERSION}/hugo_${HUGO_VERSION}_linux-${A}.tar.gz" | tar xz -C /usr/local/bin hugo
WORKDIR /src
COPY . .
# Ohne --minify: Der Minifier könnte die SSI-Kommentare entfernen.
RUN hugo && chmod -R a+rX /src/public

FROM nginx:1.27-alpine
RUN sed -i "s/worker_processes .*;/worker_processes 1;/" /etc/nginx/nginx.conf
COPY nginx/default.conf /etc/nginx/conf.d/default.conf
# Ohne COPY --chmod, damit auch der klassische Builder (Portainer) baut.
COPY nginx/15-network.sh /docker-entrypoint.d/15-network.sh
RUN chmod 755 /docker-entrypoint.d/15-network.sh
COPY --from=build /src/public/ /usr/share/nginx/html/
HEALTHCHECK --interval=60s --timeout=3s --retries=3 CMD wget -qO- http://127.0.0.1/healthz || exit 1
