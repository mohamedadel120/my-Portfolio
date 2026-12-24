// Pictures: made smaller before upload, and turned into the site's halftone
// cut-outs right here in the browser.
import { isDemo } from './store.js';

const load = (file) => new Promise((ok, no) => {
  const img = new Image();
  img.onload = () => ok(img);
  img.onerror = () => no(Error('الملف ده مش صورة، أو نوعه مش مدعوم.'));
  img.src = URL.createObjectURL(file);
});
const canvas = (w, h) => Object.assign(document.createElement('canvas'), { width: Math.round(w), height: Math.round(h) });
const blob = (c, q = 0.86) => new Promise((ok) => c.toBlob(ok, 'image/webp', q));

/// A screenshot no larger than the site shows it.
export async function shrink(file, max = 1800) {
  const img = await load(file);
  const k = Math.min(1, max / Math.max(img.width, img.height));
  const c = canvas(img.width * k, img.height * k);
  c.getContext('2d').drawImage(img, 0, 0, c.width, c.height);
  URL.revokeObjectURL(img.src);
  return blob(c);
}

const INK = [4, 43, 43];
const PAPER = [255, 244, 222];

/// Ink dots on cream paper, cut around the subject with a paper edge. A
/// picture without a transparent background is cut as a rough scrap instead.
export async function cutout(file) {
  const img = await load(file);
  const k = 880 / Math.max(img.width, img.height);
  let c = canvas(img.width * k, img.height * k);
  let x = c.getContext('2d', { willReadFrequently: true });
  x.drawImage(img, 0, 0, c.width, c.height);
  URL.revokeObjectURL(img.src);
  let d = x.getImageData(0, 0, c.width, c.height);
  let clear = 0;
  for (let i = 3; i < d.data.length; i += 4) if (d.data[i] < 40) clear++;
  const transparent = clear > d.data.length / 4 * 0.03;
  if (!transparent) {
    const { width: w, height: h } = c;
    x.globalCompositeOperation = 'destination-in';
    x.beginPath();
    for (const [a, b] of [[0.03, 0.12], [0.3, 0.02], [0.72, 0.06], [0.97, 0.01], [0.99, 0.52], [0.95, 0.97], [0.55, 0.93], [0.2, 0.99], [0.01, 0.9], [0.05, 0.5]]) x.lineTo(a * w, b * h);
    x.fill();
    d = x.getImageData(0, 0, w, h);
  }
  const { width: w, height: h } = c;

  // Trim to the subject, and stretch its greys to the full range.
  let l = w, r = 0, t = h, b = 0;
  const seen = new Uint32Array(256);
  const grey = new Uint8Array(w * h);
  for (let i = 0, p = 0; p < grey.length; p++, i += 4) {
    if (d.data[i + 3] < 40) continue;
    grey[p] = d.data[i] * 0.299 + d.data[i + 1] * 0.587 + d.data[i + 2] * 0.114;
    seen[grey[p]]++;
    const px = p % w, py = (p / w) | 0;
    if (px < l) l = px; if (px > r) r = px; if (py < t) t = py; if (py > b) b = py;
  }
  if (r <= l) throw Error('الصورة فاضية: مفيش فيها حاجة ظاهرة.');
  const total = seen.reduce((a, n) => a + n, 0);
  const at = (share) => { let n = 0, v = 0; while (v < 255 && (n += seen[v]) < total * share) v++; return v; };
  const lo = at(0.03), hi = Math.max(at(0.97), lo + 30);

  // A 45° dot screen: a pixel is ink where the picture is darker than the dot.
  const f = Math.PI * 2 / 6.2 * Math.SQRT1_2;
  for (let p = 0, i = 0; p < grey.length; p++, i += 4) {
    const px = p % w, py = (p / w) | 0;
    const v = Math.min(1, Math.max(0, (grey[p] - lo) / (hi - lo))) * 0.9 + 0.04;
    const s = (Math.cos((px + py) * f) + Math.cos((px - py) * f)) / 4 + 0.5;
    const ink = Math.min(1, Math.max(0, (s - v) * 5 + 0.5));
    for (let n = 0; n < 3; n++) d.data[i + n] = PAPER[n] + (INK[n] - PAPER[n]) * ink;
    d.data[i + 3] = d.data[i + 3] > 110 ? 255 : 0;
  }
  x.globalCompositeOperation = 'source-over';
  x.putImageData(d, 0, 0);

  // The paper edge: the silhouette in cream, pushed out all around.
  const edge = 11;
  const shape = canvas(w, h);
  const sx = shape.getContext('2d');
  sx.drawImage(c, 0, 0);
  sx.globalCompositeOperation = 'source-in';
  sx.fillStyle = `rgb(${PAPER})`;
  sx.fillRect(0, 0, w, h);
  const out = canvas(r - l + 1 + edge * 2, b - t + 1 + edge * 2);
  const o = out.getContext('2d');
  for (let a = 0; a < 28; a++) {
    const reach = edge - (a % 5) * 0.7;
    o.drawImage(shape, edge - l + Math.cos(a / 28 * Math.PI * 2) * reach, edge - t + Math.sin(a / 28 * Math.PI * 2) * reach);
  }
  o.drawImage(c, edge - l, edge - t);
  return { file: await blob(out, 0.8), transparent };
}

export const hostKey = {
  get: () => localStorage.getItem('imgbb') || '',
  set: (v) => (v ? localStorage.setItem('imgbb', v) : localStorage.removeItem('imgbb')),
};

/// Puts the picture on ImgBB, where the site's other screens are, and returns
/// its address. In the demo it stays in this tab.
export async function upload(file) {
  if (isDemo()) return URL.createObjectURL(file);
  if (!hostKey.get()) throw Error('حط مفتاح رفع الصور الأول من صفحة الإعدادات.');
  const form = new FormData();
  form.append('key', hostKey.get());
  form.append('image', file, 'image.webp');
  let r;
  try { r = await (await fetch('https://api.imgbb.com/1/upload', { method: 'POST', body: form })).json(); } catch { throw Error('الصورة ما اترفعتش. اتأكد من النت وجرّب تاني.'); }
  if (!r.success) throw Error(r.error?.code === 100 ? 'مفتاح رفع الصور غلط أو اتلغى. حط واحد جديد من الإعدادات.' : 'الصورة ما اترفعتش. جرّب تاني.');
  return r.data.url;
}
