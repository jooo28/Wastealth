export const MAX_BYTES = 8 * 1024 * 1024;
export const UID = /^[A-Za-z0-9_-]{1,128}$/;
export function allowedClaims(payload, nowSeconds) {
  const provider = payload?.firebase?.sign_in_provider;
  return typeof payload?.sub === 'string' && UID.test(payload.sub) &&
    ['password','google.com'].includes(provider) &&
    Number.isInteger(payload.auth_time) && payload.auth_time <= nowSeconds &&
    payload.auth_time >= nowSeconds - 300 &&
    Number.isInteger(payload.iat) && payload.iat <= nowSeconds;
}
export function approved(fields, nowMs) {
  const raw = fields?.validUntil?.timestampValue;
  return fields?.status?.stringValue === 'approved' && typeof raw === 'string' &&
    Number.isFinite(Date.parse(raw)) && Date.parse(raw) > nowMs;
}
export function imageType(bytes) {
  if (!(bytes instanceof Uint8Array) || bytes.length < 12 || bytes.length > MAX_BYTES) return null;
  if (bytes[0]===255 && bytes[1]===216 && bytes[2]===255 && bytes.at(-2)===255 && bytes.at(-1)===217) return 'image/jpeg';
  if ([137,80,78,71,13,10,26,10].every((v,i)=>bytes[i]===v)) return 'image/png';
  if ([82,73,70,70].every((v,i)=>bytes[i]===v) && [87,69,66,80].every((v,i)=>bytes[i+8]===v)) return 'image/webp';
  return null;
}
export function verifiedDelivery(value, cloud, publicId) {
  if (typeof value !== 'string' || value.length > 1000) return false;
  try {
    const u = new URL(value);
    return u.protocol==='https:' && u.hostname==='res.cloudinary.com' && !u.port &&
      !u.username && !u.password && !u.search && !u.hash &&
      new RegExp(`^/${cloud}/image/upload/v[0-9]+/${publicId}\\.(jpg|jpeg|png|webp)$`).test(u.pathname);
  } catch { return false; }
}
// Projects that must never be served by this function (unrelated live apps).
export const FOREIGN_PROJECTS = ['peeltexer'];
const STAGING_REFUSED = ['waste2wealth-bc2b1', ...FOREIGN_PROJECTS];
// Decide from the Edge environment whether uploads are enabled. Two explicit
// modes, both off by default:
//  - staging:    WASTEALTH_STAGING_PUBLIC_UPLOAD=1 (refuses the live project)
//  - production: WASTEALTH_PUBLIC_UPLOAD_PRODUCTION=<FIREBASE_PROJECT_ID>
//                (the value must repeat the project ID exactly)
// Returns null when the function must answer 503 not_configured.
export function uploadConfig(env) {
  const get = (k) => (typeof env?.[k] === 'string' ? env[k] : '');
  const project = get('FIREBASE_PROJECT_ID');
  const cloud = get('CLOUDINARY_CLOUD_NAME');
  const base = {
    project, cloud,
    supabase: get('SUPABASE_URL'), serviceKey: get('SUPABASE_SERVICE_ROLE_KEY'),
    key: get('CLOUDINARY_API_KEY'), secret: get('CLOUDINARY_API_SECRET'),
  };
  if (!/^[a-z][a-z0-9-]{5,29}$/.test(project) || FOREIGN_PROJECTS.includes(project)) return null;
  if (!/^[a-zA-Z0-9_-]{1,64}$/.test(cloud)) return null;
  if (!/^https:\/\/[a-z0-9-]+\.supabase\.co$/.test(base.supabase)) return null;
  if (!base.serviceKey || !/^[0-9]{6,32}$/.test(base.key) || base.secret.length < 10) return null;
  const production = get('WASTEALTH_PUBLIC_UPLOAD_PRODUCTION');
  if (production) return production === project ? { ...base, mode: 'production' } : null;
  if (get('WASTEALTH_STAGING_PUBLIC_UPLOAD') === '1' && !STAGING_REFUSED.includes(project)) return { ...base, mode: 'staging' };
  return null;
}
