'use strict';
// Local CSP probe for the Flutter web build (no deployment, no credentials).
// Serves build/web on 127.0.0.1 with the headers from vercel.json and loads it
// in headless Chromium, then prints CSP violations and page errors.
//
//   bash scripts/vercel-build.sh            # or flutter build web …
//   node release_tools/csp_probe.cjs build/web vercel.json enforce /tmp/csp.png
//   node release_tools/csp_probe.cjs build/web vercel.json report  /tmp/csp.png
//
// "enforce" sends the policy as Content-Security-Policy, which is how to test
// it before switching vercel.json from Report-Only. Needs Playwright
// (npm i -g playwright && npx playwright install chromium).
// Only the first screen is loaded: sign-in, chat, photo upload and verification
// still have to be exercised on a Vercel preview before enforcing.
const http=require('http'),fs=require('fs'),path=require('path');
const root=path.resolve(process.argv[2]), vercel=JSON.parse(fs.readFileSync(process.argv[3],'utf8'));
const enforce=process.argv[4]==='enforce';
const hdrs=vercel.headers[0].headers;
const csp=hdrs.find(h=>h.key==='Content-Security-Policy-Report-Only').value;
const types={'.js':'text/javascript','.mjs':'text/javascript','.html':'text/html','.json':'application/json','.wasm':'application/wasm','.css':'text/css','.png':'image/png','.ttf':'font/ttf','.otf':'font/otf','.svg':'image/svg+xml'};
const srv=http.createServer((req,res)=>{
  let p=decodeURIComponent(req.url.split('?')[0]); if(p==='/') p='/index.html';
  let f=path.join(root,p); if(!f.startsWith(root)||!fs.existsSync(f)||fs.statSync(f).isDirectory()) f=path.join(root,'index.html');
  for(const h of hdrs) if(!h.key.startsWith('Content-Security-Policy')&&h.key!=='Strict-Transport-Security') res.setHeader(h.key,h.value);
  res.setHeader(enforce?'Content-Security-Policy':'Content-Security-Policy-Report-Only',csp);
  res.setHeader('Content-Type',types[path.extname(f)]||'application/octet-stream'); fs.createReadStream(f).pipe(res);
}).listen(0,'127.0.0.1',async()=>{
  const {chromium}=require('playwright'); const b=await chromium.launch(); const pg=await b.newPage({viewport:{width:412,height:860}});
  const v=[]; const errs=[];
  pg.on('console',m=>{const t=m.text(); if(/Content Security Policy|Refused to/.test(t)) v.push(t.slice(0,300)); else if(m.type()==='error') errs.push(t.slice(0,160));});
  pg.on('pageerror',e=>errs.push('pageerror '+String(e).slice(0,160)));
  await pg.goto(`http://127.0.0.1:${srv.address().port}/`); await pg.waitForTimeout(15000);
  const fltGlass=await pg.evaluate(()=>!!document.querySelector('flutter-view, flt-glass-pane'));
  await pg.screenshot({path:process.argv[5]});
  console.log(JSON.stringify({mode:enforce?'enforce':'report-only',flutterViewMounted:fltGlass,violations:[...new Set(v)],otherErrors:[...new Set(errs)].slice(0,8)},null,1));
  await b.close(); srv.close();
});
