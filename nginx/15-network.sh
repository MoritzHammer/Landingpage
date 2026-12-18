#!/bin/sh
# Erzeugt die Netz-Erkennung für nginx aus Umgebungsvariablen.
#   INTERNAL_NETS   Netze, die alles sehen (Heimnetz, Wireguard), durch Leerzeichen getrennt
#   TRUSTED_PROXIES IPs/Netze eines vorgeschalteten Reverse Proxys, dessen
#                   X-Forwarded-For übernommen wird. Leer = kein Proxy.
set -eu

INTERNAL_NETS="${INTERNAL_NETS:-192.168.0.0/16 10.0.0.0/8 fd00::/8}"
TRUSTED_PROXIES="${TRUSTED_PROXIES:-}"
OUT=/var/cache/nginx/network.conf

{
  echo "# automatisch erzeugt von 15-network.sh"
  for p in $TRUSTED_PROXIES; do echo "set_real_ip_from $p;"; done
  if [ -n "$TRUSTED_PROXIES" ]; then
    echo "real_ip_header X-Forwarded-For;"
    echo "real_ip_recursive on;"
  fi
  echo "geo \$internal {"
  echo "    default 0;"
  for n in $INTERNAL_NETS; do echo "    $n 1;"; done
  echo "}"
} > "$OUT"

echo "15-network.sh: interne Netze: $INTERNAL_NETS | Proxies: ${TRUSTED_PROXIES:-keine}"
