// Aufruf aus dem Repo-Wurzelverzeichnis: node tools/normalize-icons.js site/icons/*/*.svg
// Braucht Playwright mit Chromium. Nur bei neuen Icons nötig, nicht beim Deploy.
// Normalisiert Icons: Hintergrund vereinheitlichen, Motiv auf gleiches Innen-Padding skalieren.
const {chromium}=require('playwright'); const fs=require('fs');
const files=process.argv.slice(2); const PAD=76, S=512, BOX=S-2*PAD;
(async()=>{const b=await chromium.launch();const p=await b.newPage();await p.setContent('<canvas id=c width=512 height=512></canvas>');
for(const f of files){
  const dark=f.includes('-dark'); const bg=dark?'#151515':'#F4F1EB';
  let src=fs.readFileSync(f,'utf8');
  const m=src.match(/<rect width="512" height="512"[^>]*\/>/); if(!m){console.log('skip',f);continue;}
  const open=src.match(/<svg[^>]*>/)[0];
  const title=(src.match(/<title>[\s\S]*?<\/title>/)||[''])[0];
  const style=(src.match(/<style>[\s\S]*?<\/style>/)||[''])[0];
  let inner=src.slice(src.indexOf(m[0])+m[0].length, src.lastIndexOf('</svg>')).trim();
  // falls schon normalisiert: äußere Gruppe auspacken
  const wm=inner.match(/^<g data-norm="1" transform="[^"]*">([\s\S]*)<\/g>$/); if(wm) inner=wm[1];
  const probe=`<svg xmlns="http://www.w3.org/2000/svg" viewBox="0 0 512 512" width="512" height="512">${style}${inner}</svg>`;
  const box=await p.evaluate(async(svg)=>{const img=new Image();img.src='data:image/svg+xml;charset=utf-8,'+encodeURIComponent(svg);await img.decode();
    const c=document.getElementById('c'),x=c.getContext('2d');x.clearRect(0,0,512,512);x.drawImage(img,0,0,512,512);const d=x.getImageData(0,0,512,512).data;
    let a=512,bb=512,cc=-1,dd=-1;for(let y=0;y<512;y++)for(let i=0;i<512;i++)if(d[(y*512+i)*4+3]>20){if(i<a)a=i;if(i>cc)cc=i;if(y<bb)bb=y;if(y>dd)dd=y;}
    return [a,bb,cc+1,dd+1];},probe);
  const [x0,y0,x1,y1]=box, w=x1-x0, h=y1-y0, s=BOX/Math.max(w,h);
  const tx=(S-w*s)/2-x0*s, ty=(S-h*s)/2-y0*s;
  const out=`${open}${title}${style}<rect width="512" height="512" fill="${bg}"/><g data-norm="1" transform="translate(${tx.toFixed(2)} ${ty.toFixed(2)}) scale(${s.toFixed(4)})">${inner}</g></svg>\n`;
  fs.writeFileSync(f,out); console.log(f.split('/').pop(), box.join(','), 'scale', s.toFixed(3));
}
await b.close();})();
