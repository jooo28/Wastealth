// deno test supabase/functions/_shared/cors_test.ts
import { allowedOrigins, withCors } from './cors.ts';

function assert(cond: unknown, msg: string): asserts cond { if (!cond) throw new Error(msg); }
const origins = allowedOrigins('https://wastealth.vercel.app, http://insecure.example ,https://*.evil.test');
const handler = withCors('authorization, apikey, content-type', () => new Response('{"code":"ok"}', { status: 201 }), origins);

Deno.test('only exact https origins are configurable', () => {
  assert(origins.size === 1 && origins.has('https://wastealth.vercel.app'), 'unexpected origin set');
});
Deno.test('native app requests (no Origin) pass through unchanged', async () => {
  const res = await handler(new Request('https://x.supabase.co/f', { method: 'POST' }));
  assert(res.status === 201 && res.headers.get('Access-Control-Allow-Origin') === null, 'native changed');
});
Deno.test('allowed browser origin receives CORS headers', async () => {
  const res = await handler(new Request('https://x.supabase.co/f', { method: 'POST', headers: { Origin: 'https://wastealth.vercel.app' } }));
  assert(res.status === 201 && res.headers.get('Access-Control-Allow-Origin') === 'https://wastealth.vercel.app', 'missing ACAO');
});
Deno.test('preflight from allowed origin returns 204 without running the handler', async () => {
  let ran = false;
  const h = withCors('authorization', () => { ran = true; return new Response(null); }, origins);
  const res = await h(new Request('https://x.supabase.co/f', { method: 'OPTIONS', headers: { Origin: 'https://wastealth.vercel.app' } }));
  assert(res.status === 204 && !ran && res.headers.get('Access-Control-Allow-Headers') === 'authorization', 'bad preflight');
});
Deno.test('foreign origin is refused before the handler runs', async () => {
  let ran = false;
  const h = withCors('authorization', () => { ran = true; return new Response(null); }, origins);
  for (const o of ['https://evil.test', 'http://wastealth.vercel.app', 'https://wastealth.vercel.app.evil.test']) {
    const res = await h(new Request('https://x.supabase.co/f', { method: 'POST', headers: { Origin: o } }));
    assert(res.status === 403 && res.headers.get('Access-Control-Allow-Origin') === null, `accepted ${o}`);
  }
  assert(!ran, 'handler ran');
});
