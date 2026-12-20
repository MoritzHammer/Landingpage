# Startseite – moritzhammer.org

App-Übersicht meiner Dienste: Icon mit Namen darunter. Designsprache aus
[`DESIGN.md` der Bibliothek](https://github.com/MoritzHammer/library) (Tokens, Schriften, Bauhaus-Icons).
Reines HTML + CSS, kein JavaScript, keine externen Quellen. Tag und Nacht folgen der Systemeinstellung.
Läuft in einem nginx-Container mit ca. 3 MB RAM, die Seite wiegt beim ersten Aufruf rund 100 KB.

**Sichtbarkeit:** Aus dem Internet zeigt `/` nur die öffentlichen Dienste. Aus dem Heimnetz oder über
Wireguard zeigt `/` zusätzlich die Dienste im Abschnitt „Heimnetz“. Entschieden wird serverseitig über die
IP-Adresse des Aufrufers; die interne Liste und ihre Icons (`/icons/intern/`) liefern von außen 404.

## Dienste bearbeiten

| Datei | Inhalt | Sichtbar |
|---|---|---|
| [`site/partials/public.html`](site/partials/public.html) | öffentliche Dienste | immer |
| [`site/partials/intern.html`](site/partials/intern.html) | interne Dienste | nur Heimnetz / Wireguard |

nginx fügt beide Listen per SSI in die Seiten ein, es gibt also keinen Build-Schritt. Pro Dienst ein `<li>`:

```html
<li><a class="app" href="https://dienst.moritzhammer.org" title="Dienst öffnen"><span class="app-icon"><picture><source srcset="/icons/public/dienst-dark.svg" media="(prefers-color-scheme: dark)"><img src="/icons/public/dienst-light.svg" alt="" width="72" height="72"></picture></span><span class="app-name">Dienst</span></a></li>
```

Icons liegen in `site/icons/public/` bzw. `site/icons/intern/` als `<name>-light` und `<name>-dark`
(nur SVG, 512 x 512). Neue Icons danach mit `node tools/normalize-icons.js site/icons/*/*.svg` auf einheitliches Innen-Padding bringen. Quelle sind die Dienst-Icons aus `design/icons/services/` der Bibliothek;
Habits und Info kommen aus den jeweiligen Repos. Die Heimnetz-Icons sind die Original-Logos der Dienste aus [homarr-labs/dashboard-icons](https://github.com/homarr-labs/dashboard-icons) (Router: Ubiquiti UniFi).

## Als App installieren (PWA)

Die Seite ist eine installierbare Web-App: auf dem iPhone in Safari „Teilen → Zum Home-Bildschirm“,
in Chrome/Edge „App installieren“. Der Service Worker (`site/sw.js`) speichert nur die Offline-Seite,
Schriften und CSS. Die Startseite selbst kommt immer frisch vom Server, damit die Sichtbarkeit je nach
Netz stimmt. Nach Änderungen an `sw.js` die Cache-Version (`startseite-v3`) erhöhen. Bei geänderten Icons oder CSS die `?v=` Nummer in den HTML-Dateien und Partials erhöhen, damit Browser und Cloudflare die neue Datei laden.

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
