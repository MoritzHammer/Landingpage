# Startseite – moritzhammer.org

App-Übersicht meiner Dienste: Icon mit Namen darunter. Designsprache aus
[`DESIGN.md` der Bibliothek](https://github.com/MoritzHammer/library) (Tokens, Schriften, Bauhaus-Icons).
Hugo mit dem Bauhaus-Kit-Theme, nur ein kleines Skript für Tag/Nacht, keine externen Quellen. Tag und Nacht folgen der Systemeinstellung, im Kopf lässt es sich umschalten.
Läuft in einem nginx-Container (Hugo baut nur beim Image-Build).

**Sichtbarkeit:** Aus dem Internet zeigt `/` nur die öffentlichen Dienste. Aus dem Heimnetz oder über
Wireguard zeigt `/` zusätzlich die Dienste im Abschnitt „Heimnetz“. Entschieden wird serverseitig über die
IP-Adresse des Aufrufers; die interne Liste und ihre Icons (`/icons/intern/`) liefern von außen 404.

## Dienste bearbeiten

Alle Dienste stehen in [`data/apps.yaml`](data/apps.yaml), getrennt nach `public` (immer sichtbar) und `intern` (nur Heimnetz / Wireguard). Pro Dienst ein Eintrag:

```yaml
- name: "Dienst"
  url: "https://dienst.moritzhammer.org"
  title: "Dienst öffnen"
  icon: "/icons/public/dienst"
```

Icons liegen in `static/icons/public/` bzw. `static/icons/intern/` als `<name>-light.svg` und `<name>-dark.svg` (nur SVG, 512 x 512). Quelle sind die Dienst-Icons aus `design/icons/services/` der Bibliothek; Habits und Info kommen aus den jeweiligen Repos. Die Heimnetz-Icons sind die Original-Logos der Dienste aus [homarr-labs/dashboard-icons](https://github.com/homarr-labs/dashboard-icons) (Router: Ubiquiti UniFi).

Hugo erzeugt `public.html`, `apps.html` und die Listen unter `partials/`. nginx fügt die Listen per SSI ein, deshalb baut der Container ohne `--minify` (der würde die SSI-Kommentare entfernen). Die Sichtbarkeit entscheidet weiter nginx anhand der IP.

## Laufende Quizze

Hat ein Quiz in der [Quiz-App](https://github.com/MoritzHammer/quiz) eine PIN (dort im Menü „Mit PIN beitreten lassen“), steht sein Name über den Diensten unter „Laufende Quizze“, auch von außen. Ein Tipp darauf führt zur PIN-Abfrage der Quiz-App. Ohne laufendes Quiz fehlt der Abschnitt.

nginx holt die Liste bei jedem Aufruf der Startseite aus dem Heimnetz (`QUIZ_URL`, Pfad `/mit/api/aushang`) und baut sie per SSI ein, der Browser lädt nichts von anderen Adressen. Weder Beitrittscode noch PIN stehen darin. Antwortet die Quiz-App nicht, bleibt die Startseite wie immer.

## Kit und Theme

Tokens, Schriften, Kopfzeile, Tag/Nacht und das Dienst-Raster kommen aus dem Theme [Bauhaus-Kit](https://github.com/MoritzHammer/Bauhaus-Kit) (`themes/bauhaus-kit`, `static/kit`, nie von Hand ändern). Aktualisieren: `node <kit>/tools/sync-hugo.mjs .`, prüfen: `node themes/bauhaus-kit/check.mjs .`. Eigenes liegt in `layouts/` (Seiten, Fußzeile, Logo, `sw.js`-Erzeugung in `head-extra.html`). Das kleine Skript des Kits setzt Tag oder Nacht vor dem ersten Zeichnen und merkt sich die Wahl (`mh_theme`, gleiche Regel wie Bibliothek und Info). Lokal ansehen: `hugo server`, dort fehlt SSI, die Listen erscheinen erst im Container.

## Als App installieren (PWA)

Die Seite ist eine installierbare Web-App: auf dem iPhone in Safari „Teilen → Zum Home-Bildschirm“,
in Chrome/Edge „App installieren“. Der Service Worker (`site/sw.js`) speichert nur die Offline-Seite,
Schriften und CSS. Die Startseite selbst kommt immer frisch vom Server, damit die Sichtbarkeit je nach
Netz stimmt. Der Cache-Name folgt der Kit-Version (`startseite-<Version>`), Seiten-CSS und -JS haben einen Hash im Namen.

Die App-Icons (`site/pwa/`, `site/apple-touch-icon.png`) folgen den Vorgaben der Bibliothek:
dunkle, vollflächige Fläche ohne eigene Rundung, Zeichen mittig mit 312 von 512 px, Maskable kleiner
für die sichere Zone. Neu erzeugen mit `node tools/render-pwa-icons.js` und danach die `?v=` Nummer
in `manifest.webmanifest` und den HTML-Seiten erhöhen, sonst behalten Geräte das alte Icon.

## Deployment mit Portainer

1. **Stacks → Add stack → Repository**
2. Repository URL: `https://github.com/MoritzHammer/Landingpage`, Reference: `refs/heads/main`,
   Compose path: `docker-compose.yml`
3. Unter **Environment variables** nach Bedarf setzen:

   | Variable | Bedeutung | Standard |
   |---|---|---|
   | `PORT` | Port auf dem Host (8080 ist bei dir schon belegt) | `8091` |
   | `INTERNAL_NETS` | Netze, die alles sehen, mit Leerzeichen oder Komma getrennt, **ohne Anführungszeichen**. **Wireguard-Netz ergänzen**, z. B. `192.168.178.0/24 10.8.0.0/24` | `192.168.178.0/24 10.8.0.0/24` |
   | `TRUSTED_PROXIES` | IP/Netz des Reverse Proxys (z. B. Nginx Proxy Manager, Traefik). Nur dann wird `X-Forwarded-For` ausgewertet. | leer |
   | `QUIZ_URL` | Quiz-App im Heimnetz, für die Liste der laufenden Quizze. `off` schaltet sie ab. | `http://192.168.178.90:8095` |
   | `QUIZ_PUBLIC_URL` | Adresse, auf die die Einträge der Liste zeigen | `https://quiz.moritzhammer.org` |

4. Optional **GitOps updates** aktivieren, dann zieht Portainer Änderungen aus `main` automatisch
   (Polling oder Webhook) und baut den Container neu.

### Domain moritzhammer.org

Der Container spricht nur HTTP auf Port 80. TLS übernimmt der vorhandene Reverse Proxy:

- Proxy-Host `moritzhammer.org` → `http://<docker-host>:8091`
- Die IP des Proxys (bzw. sein Docker-Netz, z. B. `172.18.0.0/16`) in `TRUSTED_PROXIES` eintragen,
  sonst sieht der Container nur die Proxy-IP.
- **Wichtig:** Docker-Netze (`172.16.0.0/12`) **nicht** in `INTERNAL_NETS` aufnehmen, sonst gilt
  jeder Aufruf über den Proxy als intern.

Damit du zu Hause bzw. über Wireguard als intern erkannt wirst, muss deine Anfrage mit deiner
lokalen IP ankommen. Am sichersten per **Split-DNS**: im Router/Pi-hole/AdGuard
`moritzhammer.org` auf die lokale IP des Proxys zeigen lassen und im Wireguard-Client diesen DNS
eintragen. Ohne Split-DNS läuft der Aufruf über die öffentliche IP (Hairpin-NAT) und du siehst
ggf. auch zu Hause nur die öffentlichen Dienste.

## Lokal testen

```sh
docker compose up --build
# intern simulieren:
INTERNAL_NETS="172.16.0.0/12" docker compose up --build
```

## Fehlersuche

```sh
docker logs startseite            # Zeile "15-network.sh: interne Netze: ..." zeigt, was erkannt wurde
docker inspect --format '{{.State.Health.Status}}' startseite
```

Ungültige Einträge in `INTERNAL_NETS` / `TRUSTED_PROXIES` werden übersprungen und im Log genannt;
der Container startet trotzdem. Nach fünf Fehlstarts hört Docker auf, neu zu starten.
