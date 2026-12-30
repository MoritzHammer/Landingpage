#!/bin/sh
# Erzeugt die Netz-Erkennung für nginx aus Umgebungsvariablen.
#   INTERNAL_NETS   Netze, die alles sehen (Heimnetz, Wireguard)
#   TRUSTED_PROXIES IPs/Netze eines vorgeschalteten Reverse Proxys, dessen
#                   X-Forwarded-For übernommen wird. Leer = kein Proxy.
# Trennzeichen: Leerzeichen, Komma oder Semikolon. Anführungszeichen werden
# entfernt, ungültige Einträge übersprungen. Die Seite startet also immer.
#   QUIZ_URL        Adresse der Quiz-App im Heimnetz, von dort kommt die Liste
#                   der laufenden Quizze. "off" schaltet sie ab.
#   QUIZ_PUBLIC_URL Adresse, auf die die Einträge der Liste zeigen.
set -u

OUT=/var/cache/nginx/network.conf
mkdir -p /var/cache/nginx

clean() { printf '%s' "$1" | tr -d "\"'" | tr ',;\t\r\n' '     '; }
valid() { printf '%s' "$1" | grep -Eq '^([0-9]{1,3}\.){3}[0-9]{1,3}(/[0-9]{1,2})?$|^[0-9A-Fa-f:]+:[0-9A-Fa-f:]*(/[0-9]{1,3})?$'; }

NETS=""
for n in $(clean "${INTERNAL_NETS:-192.168.0.0/16 10.0.0.0/8 fd00::/8}"); do
  if valid "$n"; then NETS="$NETS $n"; else echo "15-network.sh: ignoriere ungültiges Netz in INTERNAL_NETS: $n" >&2; fi
done
PROXIES=""
for p in $(clean "${TRUSTED_PROXIES:-}"); do
  if valid "$p"; then PROXIES="$PROXIES $p"; else echo "15-network.sh: ignoriere ungültigen Eintrag in TRUSTED_PROXIES: $p" >&2; fi
done

{
  echo "# automatisch erzeugt von 15-network.sh"
  for p in $PROXIES; do echo "set_real_ip_from $p;"; done
  if [ -n "$PROXIES" ]; then
    echo "real_ip_header X-Forwarded-For;"
    echo "real_ip_recursive on;"
  fi
  echo "geo \$internal {"
  echo "    default 0;"
  for n in $NETS; do echo "    $n 1;"; done
  echo "}"
} > "$OUT"

# Laufende Quizze. Ohne gültige Adresse antwortet die Stelle leer.
QUIZ=/var/cache/nginx/quiz.conf
no_quiz() { echo 'return 404;' > "$QUIZ"; }
url() { printf '%s' "$1" | tr -d "\"' \t\r\n" | sed 's,/*$,,' | grep -E '^https?://[A-Za-z0-9.-]+(:[0-9]{1,5})?$'; }
FROM=$(url "${QUIZ_URL:-off}") || FROM=""
TO=$(url "${QUIZ_PUBLIC_URL:-https://quiz.moritzhammer.org}") || TO=""
if [ -n "$FROM" ] && [ -n "$TO" ]; then
  {
    echo "proxy_pass $FROM/mit/api/aushang;"
    echo "proxy_set_header Host ${TO#*://};"
    echo "proxy_set_header X-Forwarded-Proto ${TO%%://*};"
  } > "$QUIZ"
  # Zum Beispiel ein Name, den es nicht gibt: Dann lieber ohne Quizze starten.
  if ! nginx -t -q 2>/dev/null; then
    no_quiz
    if nginx -t -q 2>/dev/null; then echo "15-network.sh: QUIZ_URL nicht nutzbar, starte ohne laufende Quizze: $FROM" >&2; fi
    FROM=""
  fi
else
  FROM=""
  no_quiz
fi

# Sicherheitsnetz: falls nginx die Konfiguration trotzdem ablehnt, ohne interne Netze starten.
if ! nginx -t -q 2>/dev/null; then
  echo "15-network.sh: Netz-Konfiguration ungültig, starte ohne interne Netze" >&2
  printf 'geo $internal {\n    default 0;\n}\n' > "$OUT"
fi

echo "15-network.sh: interne Netze:${NETS:- keine} | Proxies:${PROXIES:- keine} | Quiz: ${FROM:-aus}"
