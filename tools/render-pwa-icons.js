// Aufruf aus dem Repo-Wurzelverzeichnis: node tools/render-pwa-icons.js
// Braucht Playwright mit Chromium. Nur bei neuem Logo nötig, nicht beim Deploy.
// Erzeugt die App-Icons nach den Vorgaben aus MoritzHammer/library (design/icons/render_pngs.py):
// dunkle, vollflächige Fläche ohne eigene Rundung (iOS und Android runden selbst),
// Zeichen mittig, 312 von 512 px breit; Maskable 0,66 davon, damit es in der sicheren Zone liegt.
const {chromium}=require('playwright'); const fs=require('fs');
const BG='#131416', INK='#F4F2EC', MARK_W=408; // Zeichen liegt in 52..460 (viewBox der B-Marke)
const MARK=`<rect x="52" y="52" width="88" height="408" fill="${INK}"/><rect x="168" y="52" width="132" height="132" fill="#FBBF00"/><path d="M328 52H460V184H328Z" fill="#E6231C"/><circle cx="234" cy="394" r="66" fill="#0A58EA"/><path d="M168 212H460V300H168Z" fill="${INK}"/><path d="M328 328H460A132 132 0 0 1 328 460Z" fill="#E6231C"/>`;
const svg=(f,size)=>`<svg xmlns="http://www.w3.org/2000/svg" viewBox="0 0 512 512" width="${size}" height="${size}"><rect width="512" height="512" fill="${BG}"/><g transform="translate(256 256) scale(${f}) translate(-256 -256)">${MARK}</g></svg>`;
const PADDED=312/MARK_W, MASKABLE=0.66;
const TARGETS=[['site/pwa/icon-192.png',PADDED,192],['site/pwa/icon-512.png',PADDED,512],['site/pwa/icon-maskable-512.png',MASKABLE,512],['site/apple-touch-icon.png',PADDED,180]];
(async()=>{const b=await chromium.launch();
for(const [out,f,size] of TARGETS){const p=await b.newPage({viewport:{width:size,height:size}});
  await p.setContent(`<html><body style="margin:0">${svg(f,size)}</body></html>`);
  await p.screenshot({path:out}); await p.close(); console.log('geschrieben:',out);}
await b.close();})();
