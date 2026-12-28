import http from 'node:http'; import zlib from 'node:zlib'; import {readFileSync,existsSync,writeFileSync} from 'node:fs'; import {createRequire} from 'node:module';
const req=createRequire(import.meta.url); let pw; for (const p of ['playwright','playwright-core','/opt/node-tools/node_modules/playwright','/opt/npm-tools/node_modules/playwright','/opt/node22/lib/node_modules/playwright']) { try { pw=req(p); break } catch {} }
if(!pw) throw 'no playwright';
let sent=0,up=true; const T={html:'text/html',js:'text/javascript',json:'application/json',wasm:'application/wasm',png:'image/png',webp:'image/webp',ttf:'font/ttf',txt:'text/plain'};
const site=new URL('../site/',import.meta.url).pathname; const gz={}; const miss=new Set();
const srv=http.createServer((q,r)=>{ if(!up){q.socket.destroy();return} let p=decodeURIComponent(new URL(q.url,'http://x').pathname); if(p==='/')p='/index.html'; const f=site+p.slice(1);
 if(!existsSync(f)){miss.add(p);r.writeHead(404);return r.end()} const ext=p.split('.').pop(); let b=readFileSync(f); const h={'content-type':T[ext]??'application/octet-stream','cache-control':'no-cache'};
 if(!['png','webp','jpg'].includes(ext)){b=gz[p]??=zlib.gzipSync(b);h['content-encoding']='gzip'} sent+=b.length; r.writeHead(200,h); r.end(b)}).listen(8123);
const ctx=await pw.chromium.launchPersistentContext('/tmp/gmprof'+Date.now(),{viewport:{width:393,height:852},deviceScaleFactor:2,hasTouch:true,isMobile:true,args:['--use-gl=swiftshader','--enable-unsafe-swiftshader']});
let page=await ctx.newPage(); const errs=[]; const watch=p=>{p.on('pageerror',e=>errs.push(String(e).slice(0,300)));p.on('console',m=>m.type()==='error'&&errs.push(m.text().slice(0,300)))}; watch(page);
const ready=async p=>{await p.waitForFunction(()=>!document.getElementById('gm-loader'),null,{timeout:90000}); await p.waitForTimeout(2500)};
const t0=Date.now(); await page.goto('http://localhost:8123/'); await ready(page); console.log('first open ms',Date.now()-t0,'MB sent',(sent/1e6).toFixed(1)); await page.screenshot({path:'/tmp/s1.png'});
const api=(m,u,b,h)=>page.evaluate(async([m,u,b,h])=>{const r=await fetch(u,{method:m,body:b,headers:h});return [r.status,(await r.text()).slice(0,60),r.headers.get('content-range')]},[m,u,b,h]);
console.log('media put',await api('PUT','api/media/a-1.mp4','0123456789'),'range',await api('GET','api/media/a-1.mp4',undefined,{range:'bytes=2-5'}),'suffix',await api('GET','api/media/a-1.mp4',undefined,{range:'bytes=-3'}),'bad',await api('GET','api/media/..x'));
console.log('info',await api('GET','api/info'));
for(let i=0;i<60;i++){await page.waitForTimeout(2000); const n=await page.evaluate(async()=>(await (await caches.open('gymmane-files')).keys()).length); if(n>=1536){console.log('files cached',n,'after s',(Date.now()-t0)/1000);break}}
console.log('TOTAL download MB',(sent/1e6).toFixed(1),'storage',await page.evaluate(async()=>{const e=await navigator.storage.estimate();return (e.usage/1e6).toFixed(1)+' MB '+JSON.stringify(e.usageDetails)}));
const before=(await api('GET','api/state')); console.log('state',before);
await page.close(); up=false; page=await ctx.newPage(); watch(page); await page.goto('http://localhost:8123/'); await ready(page); console.log('OFFLINE open ok; media',await api('GET','api/media/a-1.mp4')); await page.screenshot({path:'/tmp/s2.png'});
console.log('state conflict',await api('PUT','api/state','{"x":1}',{'x-gymmane-base-rev':'999'}));
console.log('errors',errs,'404',[...miss]); globalThis.p=page; await ctx.close(); srv.close();
