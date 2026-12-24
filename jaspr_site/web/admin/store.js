// Firestore and sign-in over their public REST APIs, the same way the site
// reads them (lib/data/firestore_rest.dart). The key below only names the
// Firebase project; what may be written is decided by firestore.rules.
const KEY = 'AIzaSyB5nf1DeKl54xsHcbvmrhTFJX0Fj_oDSmc';
const ROOT = 'projects/my-website-bf9e6/databases/(default)/documents';
const API = `https://firestore.googleapis.com/v1/${ROOT}`;

// ---- values

const decode = (v) => {
  if ('mapValue' in v) return fields(v.mapValue.fields);
  if ('arrayValue' in v) return (v.arrayValue.values || []).map(decode);
  if ('integerValue' in v) return Number(v.integerValue);
  return Object.values(v)[0];
};
const fields = (f = {}) => Object.fromEntries(Object.entries(f).map(([k, v]) => [k, decode(v)]));
const encode = (v) => {
  if (v === null || v === undefined) return { nullValue: null };
  if (typeof v === 'string') return { stringValue: v };
  if (typeof v === 'boolean') return { booleanValue: v };
  if (typeof v === 'number') return Number.isInteger(v) ? { integerValue: String(v) } : { doubleValue: v };
  if (Array.isArray(v)) return { arrayValue: { values: v.map(encode) } };
  return { mapValue: { fields: Object.fromEntries(Object.entries(v).map(([k, x]) => [k, encode(x)])) } };
};

// ---- sign-in

let session = JSON.parse(localStorage.getItem('admin') || 'null');
export const isLocal = ['localhost', '127.0.0.1'].includes(location.hostname);
let demo = false;
const trial = {}; // what the demo changed: { 'projects/id': fields | null }

export const who = () => (demo ? 'تجربة' : session?.email);
export const isDemo = () => demo;
export const startDemo = () => { demo = isLocal; };

const problems = {
  INVALID_LOGIN_CREDENTIALS: 'الإيميل أو الباسورد غلط.',
  INVALID_PASSWORD: 'الإيميل أو الباسورد غلط.',
  EMAIL_NOT_FOUND: 'الإيميل أو الباسورد غلط.',
  INVALID_EMAIL: 'الإيميل مش مكتوب صح.',
  USER_DISABLED: 'الحساب ده موقوف.',
  TOO_MANY_ATTEMPTS_TRY_LATER: 'محاولات كتير. استنى شوية وجرّب تاني.',
};

async function call(url, options) {
  let r;
  try { r = await fetch(url, options); } catch { throw Error('مفيش اتصال بالإنترنت. شغلك لسه هنا، جرّب تاني.'); }
  const body = await r.json().catch(() => ({}));
  if (r.ok) return body;
  const code = String(body.error?.message || body.error || '').split(' ')[0];
  if (r.status === 403) throw Error('الحساب ده مش مسموح له يعدّل.');
  throw Error(problems[code] || `حصل خطأ (${r.status}). جرّب تاني.`);
}

const keep = (s) => { session = s; localStorage.setItem('admin', JSON.stringify(s)); };

export async function login(email, password) {
  const r = await call(`https://identitytoolkit.googleapis.com/v1/accounts:signInWithPassword?key=${KEY}`, {
    method: 'POST', headers: { 'Content-Type': 'application/json' }, body: JSON.stringify({ email, password, returnSecureToken: true }),
  });
  keep({ email: r.email, token: r.idToken, refresh: r.refreshToken, until: Date.now() + r.expiresIn * 1000 });
}

export function logout() { demo = false; session = null; localStorage.removeItem('admin'); }

async function token() {
  if (session.until - Date.now() < 60000) {
    let r;
    try {
      r = await call(`https://securetoken.googleapis.com/v1/token?key=${KEY}`, {
        method: 'POST', headers: { 'Content-Type': 'application/x-www-form-urlencoded' }, body: new URLSearchParams({ grant_type: 'refresh_token', refresh_token: session.refresh }),
      });
    } catch (e) {
      throw e.message.startsWith('مفيش') ? e : Error('الجلسة انتهت. افتح اللوحة في تاب جديد وسجّل دخول، وبعدها احفظ من هنا.');
    }
    keep({ ...session, token: r.id_token, refresh: r.refresh_token, until: Date.now() + r.expires_in * 1000 });
  }
  return session.token;
}
// Signing in again in another tab brings this one back to life.
addEventListener('storage', (e) => { if (e.key === 'admin' && e.newValue) session = JSON.parse(e.newValue); });

// ---- documents

export async function list(name) {
  const docs = [];
  let page = '';
  do {
    const r = await call(`${API}/${name}?pageSize=100${page && `&pageToken=${page}`}`, { cache: 'no-store' });
    for (const d of r.documents || []) docs.push({ _id: d.name.split('/').pop(), ...fields(d.fields) });
    page = r.nextPageToken || '';
  } while (page);
  for (const [path, change] of Object.entries(trial)) {
    const [c, id] = path.split('/');
    if (c !== name) continue;
    const i = docs.findIndex((d) => d._id === id);
    if (!change) docs.splice(i, 1);
    else if (i < 0) docs.push({ _id: id, ...change });
    else Object.assign(docs[i], change);
  }
  return docs;
}

export const newId = () => [...crypto.getRandomValues(new Uint8Array(20))].map((n) => 'ABCDEFGHIJKLMNOPQRSTUVWXYZabcdefghijklmnopqrstuvwxyz012345'[n % 58]).join('');

/// Writes all changes or none. Each change names its document and only the
/// fields it sets; every other field of the document stays as it is.
export async function save(changes) {
  if (demo) {
    for (const { path, data } of changes) trial[path] = data && { ...trial[path], ...data };
    return;
  }
  await call(`${API}:commit`, {
    method: 'POST',
    headers: { 'Content-Type': 'application/json', Authorization: `Bearer ${await token()}` },
    body: JSON.stringify({
      writes: changes.map(({ path, data }) => data
        ? { update: { name: `${ROOT}/${path}`, fields: encode(data).mapValue.fields }, updateMask: { fieldPaths: Object.keys(data) } }
        : { delete: `${ROOT}/${path}` }),
    }),
  });
}
