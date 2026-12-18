FROM nginx:1.27-alpine
RUN sed -i "s/worker_processes .*;/worker_processes 1;/" /etc/nginx/nginx.conf
COPY nginx/default.conf /etc/nginx/conf.d/default.conf
# Ohne COPY --chmod, damit auch der klassische Builder (Portainer) baut.
COPY nginx/15-network.sh /docker-entrypoint.d/15-network.sh
RUN chmod 755 /docker-entrypoint.d/15-network.sh
COPY site/ /usr/share/nginx/html/
HEALTHCHECK --interval=60s --timeout=3s --retries=3 CMD wget -qO- http://127.0.0.1/healthz || exit 1
