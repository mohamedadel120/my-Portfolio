// The portfolio's admin. The page preview, project order, addresses and the
// text of older projects all come from the site's own code (engine.js).
import { list, save, newId, login, logout, who, isDemo, isLocal, startDemo } from './store.js';
import { shrink, cutout, upload, hostKey } from './images.js';

const SITE = 'https://muhammed-adel.web.app';
const PUBLISH = 'https://github.com/mohamedadel120/my-Portfolio/actions/workflows/deploy-firebase.yml';
const $ = (s, r = document) => r.querySelector(s);
const $$ = (s, r = document) => [...r.querySelectorAll(s)];
const app = $('#app');
const esc = (v) => String(v ?? '').replace(/[&<>"']/g, (c) => `&#${c.charCodeAt(0)};`);
const clean = (v) => (v || '').trim();

let docs = []; // the projects as Firestore has them
let info = []; // the same projects as the site shows them, in its order
let jobs = [];
let work = []; // the jobs as they are being edited
let me = {};
let p = null; // the project being edited
let saved = ''; // its fields when last saved
let step = 0;
let size = 'wide';
let view = 'page';
let busy = 0; // pictures still uploading

// ---------------------------------------------------------------- helpers

let toastTimer;
function toast(html, bad = false) {
  const t = $('#toast');
  t.innerHTML = `<div class="note-t${bad ? ' bad' : ''}">${html}</div>`;
  clearTimeout(toastTimer);
  toastTimer = setTimeout(() => { t.innerHTML = ''; }, bad ? 9000 : 7000);
}
const fail = (e) => { console.error(e); toast(esc(e.message), true); };

function ask(title, text, yes, danger = false) {
  return new Promise((done) => {
    const d = document.createElement('dialog');
    d.className = 'ask-d';
    d.innerHTML = `<form method="dialog"><h2>${title}</h2><p>${text}</p><div class="row"><button class="btn ${danger ? 'red' : 'dark'}" value="yes">${yes}</button><button class="btn line" value="no" autofocus>لأ، ارجع</button></div></form>`;
    d.addEventListener('close', () => { done(d.returnValue === 'yes'); d.remove(); });
    document.body.append(d);
    d.showModal();
  });
}

const reading = (all) => JSON.stringify(all.map(({ draft, ...d }) => d));
const refresh = () => { info = JSON.parse(mInfo(reading(docs))); };
const isDraft = (id) => docs.find((d) => d._id === id)?.draft === true;

async function loadAll() {
  [docs, jobs] = await Promise.all([list('projects'), list('experiences')]);
  me = (await list('profile_info')).find((d) => d._id === 'main') || {};
  refresh();
}

// ----------------------------------------------------------------- frame

const nav = [['#/', 'المشاريع'], ['#/jobs', 'الخبرات'], ['#/me', 'بياناتك'], ['#/settings', 'الإعدادات']];
const frame = (current, body) => `
<header class="bar"><a class="logo" href="#/"><img src="/m/img/Logo-Petrol-trace.svg" alt="محمد عادل، لوحة التحكم" width="254" height="78"></a>
  <nav class="tabs" aria-label="أقسام اللوحة">${nav.map(([h, t]) => `<a href="${h}"${h === current ? ' aria-current="page"' : ''}>${t}</a>`).join('')}</nav>
  <a class="btn dark small" href="${PUBLISH}" target="_blank" rel="noopener">انشر الموقع ↗</a></header>
<div class="edge" aria-hidden="true"><span class="torn t1"></span></div>
${isDemo() ? '<p class="demo">دي تجربة على بياناتك الحقيقية من غير ما يتحفظ حاجة. لو عملت تحديث للصفحة، التعديلات هتروح.</p>' : ''}
<main class="desk">${body}</main>`;

function loginPage() {
  app.innerHTML = `<main class="door"><span class="dots-a" aria-hidden="true"></span>
  <div class="door-t"><img src="/m/img/Logo-Petrol-trace.svg" alt="محمد عادل" width="254" height="78">
    <h1><span class="strip k1"><span>لوحة</span></span><br><span class="strip k2"><span>الشغل</span></span></h1><p>من هنا تضيف مشاريعك وتعدّلها، والموقع يبني صفحاتها لوحده.</p></div>
  <form class="slip" id="login"><h2>أهلًا بيك</h2>
    <div class="f"><label for="l-e">الإيميل</label><input id="l-e" type="email" name="email" autocomplete="username" dir="ltr" required></div>
    <div class="f"><label for="l-p">الباسورد</label><input id="l-p" type="password" name="password" autocomplete="current-password" dir="ltr" required></div>
    <p class="err" role="alert"></p>
    <button class="btn dark">ادخل</button>
    ${isLocal ? '<button type="button" class="link" data-act="demo">جرّبها من غير تسجيل</button>' : ''}
  </form></main>`;
}

// -------------------------------------------------------------- projects

function home() {
  const live = info.filter((m) => !isDraft(m.id)).length;
  app.innerHTML = frame('#/', `
  <div class="head"><div><h1>مشاريعك</h1><p>${live} على الموقع${docs.length - live ? `، و${docs.length - live} مسودة` : ''}</p></div><a class="btn dark" href="#/p/new">+ مشروع جديد</a></div>
  <ul class="cards">${info.map((m, i) => {
    const flag = docs.find((d) => d._id === m.id);
    const near = (j) => info[j] && !!docs.find((d) => d._id === info[j].id)?.featured === !!flag.featured;
    return `<li class="card ${m.theme}"${m.colors}>
      <a class="card-a" href="#/p/${m.id}"><b dir="auto">${esc(m.name)}</b><span dir="auto">${esc(m.line)}</span></a>
      ${m.object ? `<img class="card-o" src="${esc(m.object.includes('/') ? m.object : `/m/img/${m.object}.webp`)}" alt="" loading="lazy">` : m.shots[0] ? `<img class="card-s" src="${esc(m.shots[0].src)}" alt="" loading="lazy">` : ''}
      <div class="card-f"><span class="chip">${flag.draft ? 'مسودة' : m.featured ? 'مميز' : m.live ? 'على المتاجر' : 'على الموقع'}</span>
        <span class="row"><button class="round" data-act="move" data-i="${i}" data-by="-1" aria-label="قدّم ${esc(m.name)}"${near(i - 1) ? '' : ' disabled'}>↑</button><button class="round" data-act="move" data-i="${i}" data-by="1" aria-label="أخّر ${esc(m.name)}"${near(i + 1) ? '' : ' disabled'}>↓</button></span></div>
    </li>`;
  }).join('')}
    <li class="card add"><a class="card-a" href="#/p/new"><i aria-hidden="true">+</i><b>مشروع جديد</b><span>خمس خطوات، وتقدر تسيبه مسودة وتكمّل بعدين.</span></a></li></ul>`);
}

async function move(i, by) {
  const order = info.map((m) => m.id);
  [order[i], order[i + by]] = [order[i + by], order[i]];
  await save(order.map((id, n) => ({ path: `projects/${id}`, data: { sortOrder: n } })));
  order.forEach((id, n) => { docs.find((d) => d._id === id).sortOrder = n; });
  refresh();
  home();
  $(`[data-act=move][data-i="${i + by}"][data-by="${by}"]:not(:disabled)`)?.focus();
}

// ---------------------------------------------------------- one project

const HEX = ['bg', 'ink', 'ac', 'on', 'paper', 'pink'];
const rgb = (h) => [1, 3, 5].map((i) => parseInt(h.slice(i, i + 2), 16));
const hex = (c) => `#${c.map((n) => Math.round(n).toString(16).padStart(2, '0')).join('')}`;
const mix = (a, b, k) => hex(rgb(a).map((n, i) => n + (rgb(b)[i] - n) * k));
const lum = (h) => rgb(h).map((n) => { n /= 255; return n <= 0.03928 ? n / 12.92 : ((n + 0.055) / 1.055) ** 2.4; }).reduce((s, n, i) => s + n * [0.2126, 0.7152, 0.0722][i], 0);
const contrast = (a, b) => { const [x, y] = [lum(a), lum(b)].sort((m, n) => n - m); return (x + 0.05) / (y + 0.05); };
const readable = (on) => { // cream or near-black, whichever reads better; pure if neither is enough
  const dark = mix(on, '#000000', 0.88);
  const best = contrast(on, '#FFF4DE') > contrast(on, dark) ? ['#FFF4DE', '#ffffff'] : [dark, '#000000'];
  return contrast(on, best[0]) >= 4.5 ? best[0] : best[1];
};
/// Two colours are chosen; the text and paper colours follow from them.
const palette = (bg, ac) => ({ bg, ac, ink: readable(bg), on: readable(ac), paper: '#FFF9EC', pink: mix(bg, '#000000', 0.82) });
const PAIRS = [['#0B6E4F', '#F9C846'], ['#14213D', '#FCA311'], ['#5B2A86', '#FFB7E0'], ['#D7263D', '#FFD23F'], ['#0077B6', '#CAF0F8'], ['#F4A259', '#5B2333'], ['#BDE0FE', '#023E8A'], ['#F7C8DA', '#9D174D']];

const KINDS = { flow: 'خطوات ورا بعض', layers: 'طبقات فوق بعض', hub: 'حاجة في النص وحواليها' };
const STEPS = ['الأساسيات', 'القصة', 'الشاشات', 'الشكل', 'المتاجر والمراجعة'];

function open(id) {
  const d = docs.find((x) => x._id === id) || {};
  const m = info.find((x) => x.id === id);
  const s = m?.story || {};
  let screens = d.showcase?.screens || [];
  if (!screens.length) screens = (d.galleryImages || []).map((url, i) => ({ url, caption: `Screen ${i + 1}`, notes: [] }));
  const skip = (m?.shots.length || 0) - screens.length; // Gomla opens with a screen the site adds itself
  p = {
    id: id || newId(), fresh: !id, slug: m?.slug || '',
    title: d.title || '', description: m?.overview || '', tech: (m?.stack || ['Flutter']).join(', '), downloads: d.downloads || '',
    featured: m?.featured || false, fixed: m?.fixed || false, draft: id ? d.draft === true : true,
    role: m?.role || '', problem: m?.problem || '', outcome: m?.outcome || '',
    android: d.androidStoreUrl || '', ios: d.iosStoreUrl || '', icon: d.storeListings?.find((l) => l.iconUrl)?.iconUrl || '',
    mode: d.showcase?.mode || 'screens',
    screens: screens.map((x, i) => ({ url: x.url, caption: x.caption || '', text: x.text ?? m?.shots[i + skip]?.text ?? '', notes: x.notes || [] })),
    line: s.line || '', audience: s.audience || '', did: (s.did || []).join('\n'), challenge: s.challenge || '', decision: s.decision || '', build: s.build || '',
    objects: s.objects || [], arabic: s.arabic || '', colors: { ...s.colors },
    diagram: s.diagram || { kind: 'flow', caption: '', nodes: [] },
  };
  saved = JSON.stringify(p);
  step = 0;
}

const lines = (t) => t.split('\n').map((x) => x.replace(/^[\s\-•]+/, '').trim()).filter(Boolean);

/// Only the fields this form edits; the rest of the document is left alone.
function toFields() {
  const old = docs.find((d) => d._id === p.id) || {};
  const nodes = p.diagram.nodes.filter((n) => clean(n.title));
  const listing = (store, on) => {
    if (!clean(on)) return [];
    const was = old.storeListings?.find((l) => l.store === store);
    return was || p.icon ? [{ developer: '', title: clean(p.title), ...was, store, iconUrl: was?.iconUrl && p.icon === JSON.parse(saved).icon ? was.iconUrl : p.icon || null }] : [];
  };
  const data = {
    title: clean(p.title), description: clean(p.description), tech: p.tech.split(/[,،\n]/).map(clean).filter(Boolean), downloads: clean(p.downloads),
    draft: p.draft, slug: p.slug || slugFor(),
    role: clean(p.role) || null, problem: clean(p.problem) || null, outcome: clean(p.outcome) || null,
    androidStoreUrl: clean(p.android) || null, iosStoreUrl: clean(p.ios) || null,
    storeListings: [...listing('play', p.android), ...listing('ios', p.ios)],
    showcase: { mode: p.mode, screens: p.screens.map((s) => ({ url: s.url, caption: clean(s.caption) || 'Screen', text: clean(s.text), notes: s.notes })) },
    story: {
      line: clean(p.line) || null, audience: clean(p.audience) || null, did: lines(p.did), challenge: clean(p.challenge) || null, decision: clean(p.decision) || null, build: clean(p.build) || null,
      objects: p.objects, arabic: clean(p.arabic) || null, colors: p.colors, diagram: nodes.length ? { ...p.diagram, caption: clean(p.diagram.caption), nodes } : null,
    },
  };
  if (!p.fixed) data.featured = p.featured;
  if (p.fresh) {
    data.sortOrder = Math.max(0, ...docs.map((d) => d.sortOrder || 0)) + 1;
    if (p.colors.bg) data.color = 0xff000000 + parseInt(p.colors.bg.slice(1), 16);
  }
  if (!old.imageUrl && p.screens[0]) data.imageUrl = p.screens[0].url;
  return data;
}

const withDraft = (data) => [...docs.filter((d) => d._id !== p.id), { ...docs.find((d) => d._id === p.id), ...data, _id: p.id }];
/// The address the site gives this project (made from the title, kept unique).
function slugFor() {
  const others = docs.filter((d) => d._id !== p.id);
  return JSON.parse(mInfo(reading([...others, { _id: p.id, title: p.title, sortOrder: 1e9 }]))).find((m) => m.id === p.id).slug;
}

const dirty = () => p && JSON.stringify(p) !== saved;

// ---- form pieces

const field = (key, label, { hint = '', area = 0, dir = 'auto', type = 'text', ph = '', max = 0, need = false } = {}) => {
  const id = `f-${key.replace(/\W/g, '-')}`;
  const v = key.split('.').reduce((o, k) => o?.[k], p);
  const attrs = `id="${id}" data-f="${key}" dir="${dir}"${ph ? ` placeholder="${esc(ph)}"` : ''}${max ? ` maxlength="${max}"` : ''}${hint ? ` aria-describedby="${id}-h"` : ''}${need ? ' required' : ''}`;
  return `<div class="f"><label for="${id}">${label}${need ? ' <em>لازم</em>' : ''}</label>${area ? `<textarea ${attrs} rows="${area}">${esc(v)}</textarea>` : `<input ${attrs} type="${type}" value="${esc(v)}">`}${hint ? `<p class="hint" id="${id}-h">${hint}</p>` : ''}</div>`;
};
const drop = (act, text, hint, many = false) => `<label class="drop"><input type="file" accept="image/*" data-up="${act}"${many ? ' multiple' : ''}><b>${text}</b><span>${hint}</span></label>`;

const forms = [
  () => `${field('title', 'اسم المشروع', { ph: 'Gomla Mobile App', need: true, dir: 'ltr' })}
    <p class="addr" dir="ltr">${SITE.replace('https://', '')}/projects/<b data-slug>${esc(p.slug || (clean(p.title) ? slugFor() : '…'))}</b></p>
    ${field('line', 'السطر اللي تحت الاسم', { ph: 'Rent smarter, move faster.', dir: 'ltr', hint: 'جملة واحدة تقول التطبيق بيعمل إيه للناس.', max: 110 })}
    ${field('description', 'وصف التطبيق', { area: 5, need: true, hint: 'جملتين أو تلاتة. الموقع بالإنجليزي، فاكتب بالإنجليزي.' })}
    ${field('tech', 'اتبنى بإيه', { dir: 'ltr', hint: 'افصل بينهم بفاصلة.' })}
    ${field('downloads', 'التحميلات أو الحالة', { dir: 'ltr', ph: '10,000+', hint: 'رقم زي <bdi>10,000+</bdi>، أو كلمة زي <bdi>Coming soon</bdi>. اكتب رقم تقدر تثبته من المتجر.' })}`,
  () => `<p class="tip">أي خانة تسيبها فاضية، مش هتظهر في الصفحة.</p>
    ${field('audience', 'التطبيق ده لمين؟', { area: 2 })}
    ${field('problem', 'المشكلة', { area: 4, hint: 'إيه اللي كان ناقص أو صعب قبل التطبيق؟' })}
    ${field('role', 'دورك', { area: 2, ph: 'Flutter developer on the mobile app.' })}
    ${field('did', 'عملت إيه بنفسك', { area: 4, hint: 'كل حاجة في سطر لوحدها.' })}
    <h2 class="part">الجزء التقني</h2>
    ${field('challenge', 'أصعب حاجة', { area: 3 })}
    ${field('decision', 'القرار اللي أخدته', { area: 3 })}
    ${field('build', 'اتنفذ إزاي', { area: 3 })}
    ${field('outcome', 'النتيجة', { area: 3, hint: 'اللي حصل فعلًا بعد الإطلاق.' })}`,
  () => `${p.mode === 'video' ? '<p class="tip">المشروع ده بيعرض فيديو وشاشات ثابتة من الموقع نفسه. لو رفعت شاشات هنا هتتعرض مكانها.</p>' : ''}
    ${drop('screens', 'ارفع شاشات التطبيق', 'اختار كذا صورة مرة واحدة. بنصغّرها قبل الرفع.', true)}
    <label class="check"><input type="checkbox" data-act="art"${p.mode === 'art' ? ' checked' : ''}> دي صور دعائية من المتجر، مش شاشات حقيقية</label>
    <ol class="shots">${p.screens.map((s, i) => `<li><img src="${esc(s.url)}" alt="الشاشة ${i + 1}" loading="lazy">
      <div>${field(`screens.${i}.caption`, 'اسم الشاشة', { dir: 'ltr', ph: 'Home' })}${field(`screens.${i}.text`, 'بتعمل إيه', { area: 2, ph: 'Home. Search, categories and the cart.' })}
      <div class="row"><button class="round" data-act="shot" data-i="${i}" data-by="-1" aria-label="قدّم الشاشة ${i + 1}"${i ? '' : ' disabled'}>↑</button><button class="round" data-act="shot" data-i="${i}" data-by="1" aria-label="أخّر الشاشة ${i + 1}"${i < p.screens.length - 1 ? '' : ' disabled'}>↓</button><button class="link red-t" data-act="shot" data-i="${i}">شيلها</button></div></div></li>`).join('')}</ol>`,
  () => {
    const own = p.colors.bg ? p.colors : themeOf(p.slug);
    return `<fieldset><legend>ألوان المشروع</legend>
    <div class="pairs">${PAIRS.map(([bg, ac], i) => `<button class="pair-b" style="--a:${bg};--b:${ac}" data-act="pair" data-i="${i}" aria-label="ألوان رقم ${i + 1}" aria-pressed="${p.colors.bg === bg && p.colors.ac === ac}"></button>`).join('')}</div>
    <div class="two"><div class="f"><label for="c-bg">الخلفية</label><input id="c-bg" type="color" data-color="bg" value="${own.bg}"></div><div class="f"><label for="c-ac">اللون المميز</label><input id="c-ac" type="color" data-color="ac" value="${own.ac}"></div></div>
    <p class="hint">لون الكلام بيتظبط لوحده عشان يفضل مقروء.</p>${p.colors.bg && !p.fresh ? '<button class="link" data-act="colors">رجّع الألوان الأصلية</button>' : ''}</fieldset>
    ${field('arabic', 'اسم التطبيق بالعربي', { dir: 'rtl', ph: 'ستوك', hint: 'بيظهر كبير ورا الموبايل.', max: 14 })}
    <fieldset><legend>القطع المقصوصة</legend><p class="hint">حاجة من عالم التطبيق: منتج، عربية، فاتورة. بنحوّلها لستايل الجرايد.</p>
    <ul class="cuts">${p.objects.map((o, i) => `<li><img src="${esc(o.includes('/') ? o : `/m/img/${o}.webp`)}" alt="القطعة ${i + 1}"><button class="link red-t" data-act="cut" data-i="${i}">شيلها</button></li>`).join('')}</ul>
    ${p.objects.length < 3 ? drop('cut', 'ارفع صورة وهنقصّها', 'أحسن نتيجة: PNG بخلفية شفافة.') : ''}</fieldset>
    <fieldset><legend>رسم يشرح التطبيق</legend>${KINDS[p.diagram.kind]
      ? `<div class="f"><label for="d-kind">شكله</label><select id="d-kind" data-f="diagram.kind">${Object.entries(KINDS).map(([k, t]) => `<option value="${k}"${k === p.diagram.kind ? ' selected' : ''}>${t}</option>`).join('')}</select></div>`
      : '<p class="hint">الرسم ده معمول مخصوص للمشروع، فتقدر تعدّل كلامه بس.</p>'}
    ${p.diagram.nodes.map((n, i) => `<div class="nodes"><b>${i + 1}</b>${field(`diagram.nodes.${i}.title`, 'العنوان', { dir: 'ltr' })}${field(`diagram.nodes.${i}.text`, 'الشرح', { dir: 'ltr' })}${KINDS[p.diagram.kind] ? `<button class="link red-t" data-act="node" data-i="${i}" aria-label="شيل الخطوة ${i + 1}">شيل</button>` : ''}</div>`).join('')}
    ${KINDS[p.diagram.kind] && p.diagram.nodes.length < 6 ? `<button class="btn line small" data-act="node">+ ضيف ${p.diagram.nodes.length ? 'كمان واحدة' : 'أول خطوة'}</button>` : ''}
    ${p.diagram.nodes.length === 1 ? '<p class="hint">الرسم بيظهر من خطوتين فأكتر.</p>' : ''}
    ${p.diagram.nodes.length ? field('diagram.caption', 'جملة تحت الرسم', { dir: 'ltr' }) : ''}</fieldset>`;
  },
  () => `${field('android', 'لينك Google Play', { dir: 'ltr', type: 'url', ph: 'https://play.google.com/…' })}
    ${field('ios', 'لينك App Store', { dir: 'ltr', type: 'url', ph: 'https://apps.apple.com/…' })}
    <fieldset><legend>أيقونة التطبيق</legend><div class="icon-r">${p.icon ? `<img src="${esc(p.icon)}" alt="أيقونة التطبيق" width="72" height="72">` : ''}${drop('icon', p.icon ? 'غيّر الأيقونة' : 'ارفع الأيقونة', 'مربعة، وبتظهر في الرئيسية.')}</div></fieldset>
    <fieldset><legend>مكانه في الموقع</legend>${p.fixed ? '<p class="hint">المشروع ده ليه مشهد مخصوص في الرئيسية، ومكانه ثابت.</p>' : `<label class="check"><input type="checkbox" data-f="featured"${p.featured ? ' checked' : ''}> مشروع مميز: ياخد مشهد كبير في الرئيسية</label>`}
    <label class="check"><input type="checkbox" data-act="live"${p.draft ? '' : ' checked'}> يظهر على الموقع</label><p class="hint">من غيرها يفضل مسودة عندك هنا بس.</p></fieldset>
    ${review()}${p.fresh ? '' : '<button class="link red-t" data-act="delete">امسح المشروع خالص</button>'}`,
];

const missing = () => [
  [!clean(p.title), 'اسم المشروع', 0, true], [!clean(p.description), 'وصف التطبيق', 0, true],
  [!clean(p.line), 'السطر اللي تحت الاسم', 0], [!clean(p.problem), 'المشكلة', 1], [!clean(p.role) && !clean(p.did), 'دورك في المشروع', 1], [!clean(p.challenge), 'أصعب حاجة', 1],
  [!p.screens.length && p.mode !== 'video', 'شاشات التطبيق', 2], [p.screens.some((s) => !clean(s.text)), 'شرح لبعض الشاشات', 2],
  [!p.objects.length, 'قطعة مقصوصة', 3], [p.fresh && !p.colors.bg, 'ألوان المشروع', 3], [p.diagram.nodes.filter((n) => clean(n.title)).length < (KINDS[p.diagram.kind] ? 2 : 1), 'الرسم', 3],
].filter(([gone]) => gone);

function review() {
  const list = missing();
  return `<section class="rev"><h2>${list.length ? 'لسه ناقص' : 'كله تمام'}</h2>${list.length ? `<ul>${list.map(([, t, s, need]) => `<li><button class="link" data-act="step" data-i="${s}">${t}</button>${need ? ' <em>لازم</em>' : ''}</li>`).join('')}</ul><p class="hint">غير المكتوب عليه «لازم»، تقدر تحفظ من غيره والجزء ده هيختفي من الصفحة.</p>` : '<p>الصفحة كاملة وجاهزة.</p>'}</section>`;
}

let themes = {};
/// The colours m.css gives an older project.
function themeOf(slug) {
  if (!themes[slug]) {
    const el = Object.assign(document.createElement('i'), { className: info.find((m) => m.id === p.id)?.theme || 't-plain' });
    document.body.append(el);
    const s = getComputedStyle(el);
    const read = (k) => { const v = s.getPropertyValue(`--${k}`).trim(); return /^#\w{3}$/.test(v) ? `#${[...v.slice(1)].map((c) => c + c).join('')}` : /^#\w{6}$/.test(v) ? v : { bg: '#ffffff', ac: '#62F5C2' }[k]; };
    themes[slug] = { bg: read('bg'), ac: read('ac') };
    el.remove();
  }
  return themes[slug];
}

function editor() {
  app.innerHTML = frame('#/', `<div class="edit">
  <section class="sheet"><div class="sheet-h"><a class="link" href="#/">كل المشاريع</a><h1 dir="auto">${esc(clean(p.title) || 'مشروع جديد')}</h1>
    <ol class="steps">${STEPS.map((t, i) => `<li><button data-act="step" data-i="${i}">${t}</button></li>`).join('')}</ol></div>
    <form id="form" novalidate></form></section>
  <aside class="look"><div class="look-h"><div class="seg" role="group" aria-label="إيه اللي يتعرض"><button data-act="view" data-v="page">صفحة المشروع</button><button data-act="view" data-v="home">في الرئيسية</button></div><div class="seg" role="group" aria-label="مقاس الشاشة"><button data-act="size" data-v="wide">كمبيوتر</button><button data-act="size" data-v="phone">موبايل</button></div></div>
    <div class="screen"><iframe title="معاينة المشروع زي ما هيظهر على الموقع" tabindex="-1"></iframe></div></aside>
  <div class="save"><p data-state></p><button class="btn line small only-s" data-act="peek">المعاينة</button><button class="btn line small" data-act="next">التالي</button><button class="btn mint" data-act="save">احفظ</button></div></div>`);
  drawStep();
  const f = $('.look iframe');
  f.addEventListener('load', () => {
    f.contentDocument.addEventListener('click', (e) => { if (e.target.closest('a')) e.preventDefault(); });
    fit(); draw(true);
  });
  f.srcdoc = '<!DOCTYPE html><html lang="en"><head><link rel="stylesheet" href="/m/m.css"><style>*{animation:none!important}body{overflow-x:hidden}</style></head><body><main id="main"></main></body></html>';
}

function drawStep() {
  $('#form').innerHTML = `<h2>${STEPS[step]}</h2>${forms[step]()}`;
  $$('.steps button').forEach((b, i) => (i === step ? b.setAttribute('aria-current', 'step') : b.removeAttribute('aria-current')));
  $('[data-act=next]').hidden = step === STEPS.length - 1;
  state();
}

function state() {
  const el = $('[data-state]');
  if (!el) return;
  el.textContent = busy ? 'بنرفع الصور…' : dirty() ? 'فيه تعديلات لسه ما اتحفظتش' : p.fresh ? 'لسه ما كتبتش حاجة' : p.draft ? 'محفوظ كمسودة' : 'محفوظ';
  $('[data-act=save]').disabled = !!busy || !dirty();
}

/// Redraws the preview from the form, with the site's own code.
let drawTimer;
function draw(jump = false) {
  clearTimeout(drawTimer);
  drawTimer = setTimeout(() => {
    const doc = $('.look iframe')?.contentDocument;
    const main = doc?.getElementById('main');
    if (!main || !p) return;
    const data = toFields();
    if (!data.title) data.title = 'New project';
    const all = reading(withDraft(data));
    if (view === 'page') main.innerHTML = mCasePage(all, p.id);
    else {
      main.innerHTML = mScenes(all);
      const slug = JSON.parse(mInfo(all)).find((m) => m.id === p.id).slug;
      const mine = doc.getElementById(`w-${slug}`) || main.querySelector(`.tile[href="/projects/${CSS.escape(slug)}"]`);
      const wrap = doc.createElement('section');
      wrap.className = mine.matches('.tile') ? 'more' : 'work';
      wrap.append(mine);
      main.replaceChildren(wrap);
    }
    const spot = view === 'page' && jump && main.querySelector(['.ch', '.who', '.walk', step === 3 && document.activeElement?.closest('.nodes') ? '.eng' : '.ch', '.ch'][step]);
    if (spot) doc.defaultView.scrollTo(0, spot.offsetTop - (step === 1 || step === 2 ? 40 : 0));
  }, jump ? 0 : 160);
}

function fit() {
  const box = $('.screen'), f = $('.look iframe');
  if (!f) return;
  const w = size === 'wide' ? 1280 : 390;
  const k = Math.min(1, box.clientWidth / w);
  f.style.cssText = `width:${w}px;height:${box.clientHeight / k}px;transform:scale(${k});inset-inline-start:${Math.max(0, (box.clientWidth - w * k) / 2)}px`;
  $$('[data-act=size]').forEach((b) => b.setAttribute('aria-pressed', b.dataset.v === size));
  $$('[data-act=view]').forEach((b) => b.setAttribute('aria-pressed', b.dataset.v === view));
}
addEventListener('resize', fit);

const badLink = (v, host) => clean(v) && !(URL.canParse(clean(v)) && new URL(clean(v)).protocol === 'https:' && new URL(clean(v)).hostname === host);

async function saveProject() {
  const need = missing().find((m) => m[3]);
  const wrong = badLink(p.android, 'play.google.com') ? ['android', 'لينك Google Play مش مظبوط. لازم يبدأ بـ https://play.google.com'] : badLink(p.ios, 'apps.apple.com') ? ['ios', 'لينك App Store مش مظبوط. لازم يبدأ بـ https://apps.apple.com'] : null;
  if (need || wrong) {
    step = need ? need[2] : 4;
    drawStep();
    const el = need ? $$('#form [required]').find((x) => !clean(x.value)) : $(`#f-${wrong[0]}`);
    el?.setAttribute('aria-invalid', 'true');
    el?.focus();
    return toast(need ? `اكتب ${need[1]} الأول.` : wrong[1], true);
  }
  const data = toFields();
  const now = JSON.stringify(p);
  busy++; state();
  try {
    await save([{ path: `projects/${p.id}`, data }]);
  } finally { busy--; state(); }
  docs = withDraft(data);
  refresh();
  const same = JSON.stringify(p) === now;
  const fresh = p.fresh;
  p.fresh = false;
  p.slug = data.slug;
  saved = same ? JSON.stringify(p) : JSON.stringify({ ...JSON.parse(now), fresh: false, slug: data.slug });
  if (fresh) history.replaceState(null, '', `#/p/${p.id}`);
  drawStep();
  toast(p.draft ? 'اتحفظ كمسودة. الموقع مش هيعرضه لحد ما تعلّم على «يظهر على الموقع».' : `اتحفظ. هيظهر مع تحديث الموقع اليومي، أو <a href="${PUBLISH}" target="_blank" rel="noopener">انشره دلوقتي</a>.`);
}

async function addPictures(kind, files) {
  const target = p;
  for (const file of files) {
    busy++; state();
    try {
      if (kind === 'cut') {
        const cut = await cutout(file);
        target.objects.push(await upload(cut.file));
        if (!cut.transparent) toast('الصورة خلفيتها مش شفافة، فقصّيناها زي قصاصة ورق. لو عايز شكل القطعة نفسه، ارفع PNG بخلفية شفافة.');
      } else {
        const url = await upload(await shrink(file, kind === 'icon' ? 256 : 1800));
        if (kind === 'icon') target.icon = url;
        else {
          target.screens.push({ url, caption: '', text: '', notes: [] });
          if (target.mode === 'video') target.mode = 'screens';
        }
      }
    } catch (e) { fail(e); break; } finally { busy--; }
  }
  if (p === target && $('#form')) { drawStep(); draw(true); }
}

// ------------------------------------------------- experience, profile

const jobForm = (j, i) => `<li class="paper-c"><form data-job="${i}">
  <div class="two"><div class="f"><label for="j${i}c">الشركة</label><input id="j${i}c" name="company" dir="auto" value="${esc(j.company)}" required></div><div class="f"><label for="j${i}r">الوظيفة</label><input id="j${i}r" name="role" dir="auto" value="${esc(j.role)}" required></div></div>
  <div class="f"><label for="j${i}p">المدة</label><input id="j${i}p" name="period" dir="ltr" value="${esc(j.period)}" placeholder="2025 - now" required pattern=".*\\d{4}.*"><p class="hint">اكتب السنة بأربع أرقام، الترتيب بيمشي عليها. لو لسه شغال هناك اكتب <bdi>now</bdi>.</p></div>
  <div class="f"><label for="j${i}a">عملت إيه</label><textarea id="j${i}a" name="achievements" rows="5" dir="auto">${esc((j.achievements || []).join('\n'))}</textarea><p class="hint">كل حاجة في سطر.</p></div>
  <div class="row"><button class="btn dark small">احفظ</button><button type="button" class="link red-t" data-act="job-del" data-i="${i}">امسح</button></div></form></li>`;

const year = (j) => +(/\d{4}/.exec(j.period || '')?.[0] || 0);
function jobsPage() {
  app.innerHTML = frame('#/jobs', `<div class="head"><div><h1>خبراتك</h1><p>الأحدث بيظهر الأول على الموقع.</p></div><button class="btn dark" data-act="job-add">+ خبرة جديدة</button></div><ul class="stack">${work.map(jobForm).join('')}</ul>`);
}

const ME = [['professionalSummary', 'نبذة عنك', 'area'], ['email', 'الإيميل', 'email'], ['phone', 'التليفون', 'tel'], ['location', 'المكان', 'text'], ['cvUrl', 'لينك الـ CV', 'url']];
function mePage() {
  app.innerHTML = frame('#/me', `<div class="head"><div><h1>بياناتك</h1><p>دي اللي بتظهر في «عني» و«تواصل معايا».</p></div></div>
  <form class="paper-c" id="me">${ME.map(([k, t, type]) => `<div class="f"><label for="m-${k}">${t}</label>${type === 'area' ? `<textarea id="m-${k}" name="${k}" rows="6" dir="auto">${esc(me[k])}</textarea>` : `<input id="m-${k}" name="${k}" type="${type}" dir="${type === 'text' ? 'auto' : 'ltr'}" value="${esc(me[k])}"${k === 'phone' ? '' : ' required'}>`}</div>`).join('')}
  <button class="btn dark">احفظ</button></form>`);
}

function settingsPage() {
  app.innerHTML = frame('#/settings', `<div class="head"><div><h1>الإعدادات</h1></div></div>
  <form class="paper-c" id="host"><h2>رفع الصور</h2><p>الصور بتترفع على ImgBB. اعمل مفتاح من <a href="https://api.imgbb.com/" target="_blank" rel="noopener">صفحة المفاتيح</a> وحطه هنا مرة واحدة. بيتحفظ على الجهاز ده بس.</p>
    <div class="f"><label for="k">مفتاح ImgBB</label><input id="k" name="key" type="password" dir="ltr" autocomplete="off" value="${esc(hostKey.get())}"></div><button class="btn dark small">احفظ المفتاح</button></form>
  <section class="paper-c"><h2>النشر</h2><p>الموقع بيتحدّث لوحده مرة كل يوم. لو عايز التعديل يظهر دلوقتي، افتح صفحة النشر على GitHub ودوس <bdi>Run workflow</bdi>.</p><a class="btn dark small" href="${PUBLISH}" target="_blank" rel="noopener">افتح صفحة النشر ↗</a></section>
  <section class="paper-c"><h2>حسابك</h2><p>داخل باسم <bdi>${esc(who())}</bdi></p><button class="btn line small" data-act="logout">اخرج</button></section>`);
}

// ---------------------------------------------------------------- events

let at = location.hash;
let formDirty = false; // jobs, profile and settings
async function route() {
  if (!who()) return loginPage();
  const next = location.hash || '#/';
  if ((dirty() || formDirty) && next !== at && !(await ask('تسيب التعديلات؟', 'فيه تعديلات لسه ما اتحفظتش، ولو خرجت هتروح.', 'اخرج من غير حفظ', true))) {
    history.replaceState(null, '', at);
    return;
  }
  at = next;
  p = null; formDirty = false;
  work = structuredClone(jobs).sort((a, b) => year(b) - year(a));
  const id = next.match(/^#\/p\/(.+)$/)?.[1];
  if (id) {
    if (id !== 'new' && !docs.some((d) => d._id === id)) { location.hash = '#/'; return; }
    open(id === 'new' ? null : id);
    editor();
  } else ({ '#/jobs': jobsPage, '#/me': mePage, '#/settings': settingsPage }[next] || home)();
  scrollTo(0, 0);
}
addEventListener('hashchange', () => { if ((location.hash || '#/') !== at) route(); });
addEventListener('beforeunload', (e) => { if (dirty() || formDirty) e.preventDefault(); });

async function enter() {
  app.innerHTML = '<p class="boot">بنجيب مشاريعك…</p>';
  try { await loadAll(); } catch (e) {
    app.innerHTML = `<p class="boot">${esc(e.message)}<br><button class="btn dark" data-act="retry">جرّب تاني</button></p>`;
    return;
  }
  at = location.hash || '#/';
  route();
}

const acts = {
  demo: () => { startDemo(); return enter(); },
  retry: enter,
  logout: async () => {
    logout(); p = null; location.hash = '#/'; loginPage();
  },
  move: (b) => move(+b.dataset.i, +b.dataset.by),
  step: (b) => { step = +b.dataset.i; drawStep(); draw(true); $('.sheet').scrollIntoView({ block: 'start' }); },
  next: () => { step++; drawStep(); draw(true); $('.sheet').scrollIntoView({ block: 'start' }); },
  save: saveProject,
  view: (b) => { view = b.dataset.v; fit(); draw(true); },
  size: (b) => { size = b.dataset.v; fit(); },
  peek: (b) => { const on = $('.edit').classList.toggle('peek'); b.textContent = on ? 'ارجع للكتابة' : 'المعاينة'; fit(); draw(true); },
  shot: (b) => {
    const i = +b.dataset.i;
    const [s] = p.screens.splice(i, 1);
    if (b.dataset.by) p.screens.splice(i + +b.dataset.by, 0, s);
    drawStep(); draw();
  },
  art: (b) => { p.mode = b.checked ? 'art' : 'screens'; draw(); state(); },
  live: (b) => { p.draft = !b.checked; state(); },
  pair: (b) => { p.colors = palette(...PAIRS[b.dataset.i]); drawStep(); draw(); $$('.pair-b')[b.dataset.i].focus(); },
  colors: () => { p.colors = {}; drawStep(); draw(); },
  cut: (b) => { p.objects.splice(+b.dataset.i, 1); drawStep(); draw(); },
  node: (b) => {
    if (b.dataset.i) p.diagram.nodes.splice(+b.dataset.i, 1);
    else p.diagram.nodes.push({ title: '', text: '' });
    drawStep(); draw();
    if (!b.dataset.i) $(`#f-diagram-nodes-${p.diagram.nodes.length - 1}-title`).focus();
  },
  delete: async () => {
    if (!(await ask(`تمسح ${esc(p.title)}؟`, 'المشروع وصفحته هيتشالوا من الموقع مع أول تحديث، ومش هينفع ترجّعهم. لو عايز تخفيه بس، خليه مسودة.', 'امسحه', true))) return;
    await save([{ path: `projects/${p.id}`, data: null }]);
    docs = docs.filter((d) => d._id !== p.id);
    refresh(); p = null; location.hash = '#/';
    toast('المشروع اتمسح.');
  },
  'job-add': () => { work.unshift({ company: '', role: 'Flutter Developer', period: '', achievements: [] }); jobsPage(); $('#j0c').focus(); },
  'job-del': async (b) => {
    const j = work[b.dataset.i];
    if (j._id) {
      if (!(await ask(`تمسح ${esc(j.company)}؟`, 'هتتشال من الموقع مع أول تحديث، ومش هينفع ترجّعها.', 'امسحها', true))) return;
      await save([{ path: `experiences/${j._id}`, data: null }]);
      jobs = jobs.filter((x) => x._id !== j._id);
      toast('الخبرة اتمسحت.');
    }
    work = work.filter((x) => x !== j); formDirty = work.some((x) => x.dirty); jobsPage();
  },
};
document.addEventListener('click', async (e) => {
  const b = e.target.closest('[data-act]');
  if (!b || b.disabled) return;
  if (b.type !== 'checkbox') e.preventDefault();
  try { await acts[b.dataset.act](b); } catch (err) { fail(err); }
});

app.addEventListener('input', (e) => {
  const el = e.target;
  if (el.dataset.color) {
    const own = p.colors.bg ? p.colors : themeOf(p.slug);
    p.colors = palette(el.dataset.color === 'bg' ? el.value : own.bg, el.dataset.color === 'ac' ? el.value : own.ac);
  } else if (el.dataset.f) {
    const path = el.dataset.f.split('.');
    const last = path.pop();
    path.reduce((o, k) => o[k], p)[last] = el.type === 'checkbox' ? el.checked : el.value;
    el.removeAttribute('aria-invalid');
    if ($('#toast .bad')) $('#toast').innerHTML = '';
    if (last === 'title' && !path.length) {
      $('.sheet h1').textContent = clean(p.title) || 'مشروع جديد';
      if (!p.slug) $('[data-slug]').textContent = clean(p.title) ? slugFor() : '…';
    }
  } else {
    if (p === null && el.closest('.desk form')) formDirty = true;
    const job = work[el.form?.dataset.job];
    if (job) { job[el.name] = el.name === 'achievements' ? el.value.split('\n') : el.value; job.dirty = true; }
    return;
  }
  state(); draw();
});
app.addEventListener('change', (e) => {
  if (e.target.dataset.up) { addPictures(e.target.dataset.up, [...e.target.files]); }
  if (e.target.dataset.f === 'diagram.kind') drawStep();
});
for (const type of ['dragover', 'dragleave', 'drop']) {
  document.addEventListener(type, (e) => {
    if (type !== 'dragleave') e.preventDefault(); // a dropped picture never replaces the page
    const zone = e.target.closest?.('.drop');
    if (!zone) return;
    zone.classList.toggle('over', type === 'dragover');
    if (type === 'drop') addPictures($('input', zone).dataset.up, [...e.dataTransfer.files].slice(0, $('input', zone).multiple ? 99 : 1));
  });
}

app.addEventListener('submit', async (e) => {
  e.preventDefault();
  const f = e.target;
  const v = Object.fromEntries(new FormData(f));
  const b = $('button:not([type=button])', f);
  if (f.id === 'form') return;
  b.disabled = true;
  try {
    if (f.id === 'login') {
      $('.err', f).textContent = '';
      try { await login(v.email.trim(), v.password); } catch (err) { $('.err', f).textContent = err.message; return; }
      await enter();
    } else if (f.id === 'host') {
      hostKey.set(v.key.trim()); formDirty = false;
      toast(v.key.trim() ? 'المفتاح اتحفظ على الجهاز ده.' : 'المفتاح اتشال.');
    } else if (f.id === 'me') {
      const data = Object.fromEntries(ME.map(([k]) => [k, v[k].trim()]));
      await save([{ path: 'profile_info/main', data }]);
      Object.assign(me, data); formDirty = false;
      toast('بياناتك اتحفظت.');
    } else if (f.dataset.job) {
      const j = work[f.dataset.job];
      const data = { company: v.company.trim(), role: v.role.trim(), period: v.period.trim(), achievements: lines(v.achievements) };
      const id = j._id || newId();
      await save([{ path: `experiences/${id}`, data }]);
      Object.assign(j, data, { _id: id, dirty: false });
      jobs = [...jobs.filter((x) => x._id !== id), { ...data, _id: id }];
      formDirty = work.some((x) => x.dirty);
      toast('الخبرة اتحفظت.');
    }
  } catch (err) { fail(err); } finally { b.disabled = false; }
});

if (who()) enter(); else loginPage();
