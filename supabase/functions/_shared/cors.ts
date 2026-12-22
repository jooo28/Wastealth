// Browser (Flutter Web on Vercel) access to Edge Functions.
// Native Android requests carry no Origin header and are passed through
// unchanged. Browser requests are accepted only from the exact HTTPS origins
// listed in the ALLOWED_WEB_ORIGINS secret (comma separated), e.g.
//   ALLOWED_WEB_ORIGINS=https://wastealth.vercel.app,https://www.example.edu
// Authentication is still the Firebase ID token verified by each function;
// CORS only lets the browser deliver the request.
const ORIGIN = /^https:\/\/[a-z0-9.-]+(:[0-9]{1,5})?$/;

export function allowedOrigins(raw: string | undefined): Set<string> {
  return new Set((raw ?? '').split(',').map((s) => s.trim().toLowerCase()).filter((s) => ORIGIN.test(s)));
}

export function withCors(
  allowHeaders: string,
  handler: (req: Request) => Response | Promise<Response>,
  origins: Set<string> = allowedOrigins(Deno.env.get('ALLOWED_WEB_ORIGINS')),
): (req: Request) => Promise<Response> {
  return async (req: Request) => {
    const origin = req.headers.get('Origin');
    if (origin === null) return await handler(req);
    if (!origins.has(origin.toLowerCase())) {
      return new Response(JSON.stringify({ code: 'origin_not_allowed' }), {
        status: 403,
        headers: { 'Content-Type': 'application/json', 'Cache-Control': 'no-store', Vary: 'Origin' },
      });
    }
    const cors: Record<string, string> = {
      'Access-Control-Allow-Origin': origin,
      'Access-Control-Allow-Methods': 'POST, OPTIONS',
      'Access-Control-Allow-Headers': allowHeaders,
      'Access-Control-Max-Age': '600',
      Vary: 'Origin',
    };
    if (req.method === 'OPTIONS') return new Response(null, { status: 204, headers: cors });
    const res = await handler(req);
    const headers = new Headers(res.headers);
    for (const [k, v] of Object.entries(cors)) headers.set(k, v);
    return new Response(res.body, { status: res.status, statusText: res.statusText, headers });
  };
}
