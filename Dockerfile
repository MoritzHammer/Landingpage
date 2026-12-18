FROM nginx:1.27-alpine
RUN sed -i "s/worker_processes .*;/worker_processes 1;/" /etc/nginx/nginx.conf
COPY nginx/default.conf /etc/nginx/conf.d/default.conf
COPY --chmod=755 nginx/15-network.sh /docker-entrypoint.d/15-network.sh
COPY site/ /usr/share/nginx/html/
HEALTHCHECK --interval=60s --timeout=3s CMD wget -qO- http://127.0.0.1/healthz || exit 1
