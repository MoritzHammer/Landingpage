# Startseite – moritzhammer.org

Schlichte App-Übersicht meiner Dienste: Icon mit Namen darunter, wie auf einem Handy-Homescreen.
Reines HTML + CSS, kein JavaScript, keine externen Schriften oder Bibliotheken. Läuft in einem
nginx-Container mit ca. 3 MB RAM.

**Sichtbarkeit:** Aus dem Heimnetz oder über Wireguard zeigt `/` alle Dienste. Aus dem Internet
zeigt `/` nur eine leere Seite, die Dienstliste (`apps.html`) und die Icons (`/icons/`) liefern 404.
Entschieden wird serverseitig über die IP-Adresse des Aufrufers, die Liste verlässt den Server also
nie nach außen.

## Dienste bearbeiten

Alles steht in [`site/apps.html`](site/apps.html). Pro Dienst ein `<li>`:

```html
<!-- mit Icon-Datei (site/icons/, quadratisch, z. B. 128×128 PNG oder SVG) -->
<li><a class="app" href="https://dienst.moritzhammer.org"><img src="/icons/dienst.svg" alt="" width="64" height="64"><span>Dienst</span></a></li>

<!-- ohne Icon-Datei: Buchstabe auf Farbe -->
<li><a class="app" href="https://dienst.moritzhammer.org"><b class="mono" style="background:#0a84ff">D</b><span>Dienst</span></a></li>
```

Weitere Gruppen: einfach ein neues `<h2>` mit eigener `<ul class="grid">` darunter.
Farben und Größen stehen oben in [`site/style.css`](site/style.css) (`:root`).

## Deployment mit Portainer

1. **Stacks → Add stack → Repository**
2. Repository URL: `https://github.com/MoritzHammer/Landingpage`, Reference: `refs/heads/main`,
   Compose path: `docker-compose.yml`
3. Unter **Environment variables** nach Bedarf setzen:

   | Variable | Bedeutung | Standard |
   |---|---|---|
   | `PORT` | Port auf dem Host | `8080` |
   | `INTERNAL_NETS` | Netze, die alles sehen, mit Leerzeichen getrennt. **Wireguard-Netz ergänzen**, z. B. `192.168.178.0/24 10.8.0.0/24` | `192.168.0.0/16 10.0.0.0/8 fd00::/8` |
   | `TRUSTED_PROXIES` | IP/Netz des Reverse Proxys (z. B. Nginx Proxy Manager, Traefik). Nur dann wird `X-Forwarded-For` ausgewertet. | leer |

4. Optional **GitOps updates** aktivieren, dann zieht Portainer Änderungen aus `main` automatisch
   (Polling oder Webhook) und baut den Container neu.

### Domain moritzhammer.org

Der Container spricht nur HTTP auf Port 80. TLS übernimmt der vorhandene Reverse Proxy:

- Proxy-Host `moritzhammer.org` → `http://<docker-host>:8080`
- Die IP des Proxys (bzw. sein Docker-Netz, z. B. `172.18.0.0/16`) in `TRUSTED_PROXIES` eintragen,
  sonst sieht der Container nur die Proxy-IP.
- **Wichtig:** Docker-Netze (`172.16.0.0/12`) **nicht** in `INTERNAL_NETS` aufnehmen, sonst gilt
  jeder Aufruf über den Proxy als intern.

Damit du zu Hause bzw. über Wireguard als intern erkannt wirst, muss deine Anfrage mit deiner
lokalen IP ankommen. Am sichersten per **Split-DNS**: im Router/Pi-hole/AdGuard
`moritzhammer.org` auf die lokale IP des Proxys zeigen lassen und im Wireguard-Client diesen DNS
eintragen. Ohne Split-DNS läuft der Aufruf über die öffentliche IP (Hairpin-NAT) und du siehst
ggf. auch zu Hause die leere Seite.

## Lokal testen

```sh
docker compose up --build
# intern simulieren:
INTERNAL_NETS="172.16.0.0/12" docker compose up --build
```
