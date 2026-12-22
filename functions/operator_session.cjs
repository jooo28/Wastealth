'use strict';
// Local workstation capability, not a substitute for workstation security or IAM.
const {randomBytes,randomUUID,timingSafeEqual}=require('node:crypto');
const token=()=>randomBytes(32).toString('hex');
const same=(a,b)=>typeof a==='string'&&typeof b==='string'&&/^[a-f0-9]{64}$/.test(a)&&/^[a-f0-9]{64}$/.test(b)&&timingSafeEqual(Buffer.from(a,'hex'),Buffer.from(b,'hex'));
class RequestError extends Error { constructor(status,message){super(message);this.status=status;} }
function requireProject(project,confirmation,env=process.env){
 if(typeof project!=='string'||!/^[a-z][a-z0-9-]{4,29}$/.test(project)||project.startsWith('demo-')||confirmation!==project||env.FIRESTORE_EMULATOR_HOST||env.FIREBASE_AUTH_EMULATOR_HOST)throw Error('Explicit matching project confirmation required; demo/emulator targets are not allowed.');
}
function createSession({port,cookieName,now=Date.now,idleMs=15*60*1000,maxMs=2*60*60*1000}={}){
 if(!Number.isInteger(port)||port<1024||port>65535||!/^wastealth_[a-z]+$/.test(cookieName||''))throw Error('Invalid local console configuration');
 const host=`127.0.0.1:${port}`,origin=`http://${host}`;
 let bootstrap=token(),session=null,created=0,last=0,closed=false;
 const auditSessionId=randomUUID();
 const cookie=(value,seconds)=>`${cookieName}=${value}; Path=/; HttpOnly; SameSite=Strict; Max-Age=${seconds}`;
 const clearCookie=cookie('',0);
 function authorize(req){
  if(req.headers.host!==host||req.socket?.remoteAddress!=='127.0.0.1')throw new RequestError(403,'Forbidden');
  if(!['GET','POST'].includes(req.method))throw new RequestError(405,'Method not allowed');
  if(req.headers['sec-fetch-site']&&!['same-origin','none'].includes(req.headers['sec-fetch-site']))throw new RequestError(403,'Cross-origin request denied');
  if(typeof req.url!=='string'||!req.url.startsWith('/')||req.url.startsWith('//')||req.url.includes('\\')||req.url.length>4096)throw new RequestError(400,'Invalid request');
  const u=new URL(req.url,origin);
  if(u.origin!==origin)throw new RequestError(403,'Forbidden');
  const keys=[...u.searchParams.keys()];if(new Set(keys).size!==keys.length)throw new RequestError(400,'Duplicate parameters');
  if(closed)throw new RequestError(401,'Session ended. Restart the private console.');
  const t=now();
  if(req.method==='GET'&&u.pathname==='/'&&keys.length===1&&keys[0]==='key'&&same(u.searchParams.get('key'),bootstrap)){
   bootstrap=null;session=token();created=last=t;
   return {redirect:true,setCookie:cookie(session,Math.floor(maxMs/1000))};
  }
  if(u.searchParams.has('key'))throw new RequestError(403,'Invalid or used startup link.');
  if(!session||t-created>=maxMs||t-last>=idleMs||t<last){if(session){closed=true;session=null;}throw new RequestError(401,'Session missing or expired. Restart the private console.');}
  const values=String(req.headers.cookie||'').split(';').map(x=>x.trim()).filter(x=>x.startsWith(cookieName+'=')).map(x=>x.slice(cookieName.length+1));
  if(values.length!==1||!same(values[0],session))throw new RequestError(403,'Open the private startup URL printed in the terminal.');
  if(req.method==='POST'&&req.headers.origin!==origin)throw new RequestError(403,'Invalid origin');
  last=t;return {url:u};
 }
 function logout(){closed=true;bootstrap=session=null;return clearCookie;}
 return {host,origin,startUrl:`${origin}/?key=${bootstrap}`,authorize,logout,auditSessionId,clearCookie};
}
async function readForm(req,{maxBytes,allowed}){
 if(String(req.headers['content-type']||'').split(';')[0].trim().toLowerCase()!=='application/x-www-form-urlencoded')throw new RequestError(415,'Invalid form type');
 const length=req.headers['content-length'];if(length!==undefined&&(!/^\d+$/.test(String(length))||Number(length)>maxBytes))throw new RequestError(413,'Form too large');
 const chunks=[];let total=0;for await(const chunk of req){const b=Buffer.from(chunk);total+=b.length;if(total>maxBytes)throw new RequestError(413,'Form too large');chunks.push(b);}
 const form=new URLSearchParams(Buffer.concat(chunks).toString('utf8'));
 const keys=[...form.keys()];if(new Set(keys).size!==keys.length||keys.some(x=>!allowed.includes(x)))throw new RequestError(400,'Invalid form fields');
 return form;
}
function securityHeaders(type='text/html; charset=utf-8'){
 return {'Content-Type':type,'Cache-Control':'no-store, max-age=0','Pragma':'no-cache','X-Content-Type-Options':'nosniff','X-Frame-Options':'DENY','Referrer-Policy':'same-origin','Cross-Origin-Resource-Policy':'same-origin','Content-Security-Policy':"default-src 'none'; style-src 'unsafe-inline'; img-src 'self'; form-action 'self'; frame-ancestors 'none'; base-uri 'none'"};
}
function gate(req,res,session){
 try{const result=session.authorize(req);if(result.redirect){res.writeHead(303,{...securityHeaders(),'Referrer-Policy':'no-referrer','Set-Cookie':result.setCookie,Location:'/'});res.end();return null;}return result.url;}
 catch(e){res.writeHead(e instanceof RequestError?e.status:400,securityHeaders('text/plain; charset=utf-8'));res.end(e instanceof RequestError?e.message:'Invalid request');return null;}
}
function finishSession(req,res,session,u){if(req.method==='POST'&&u.pathname==='/logout'){res.writeHead(200,{...securityHeaders('text/plain; charset=utf-8'),'Set-Cookie':session.logout()});res.end('Session ended. Close this tab and stop the console in your terminal.');return true;}return false;}
module.exports={RequestError,requireProject,createSession,readForm,securityHeaders,gate,finishSession};
