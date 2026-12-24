// Design M behaviour. No dependencies. Everything on the page reads and works
// without it; this adds the reveals, parallax, decks, walkthrough, lightbox,
// menu and the contact form.
(() => {
  window.__m = 1;
  const $ = (s, r = document) => r.querySelector(s);
  const $$ = (s, r = document) => [...r.querySelectorAll(s)];
  const still = matchMedia('(prefers-reduced-motion: reduce)').matches;
  const fine = matchMedia('(hover: hover) and (pointer: fine)').matches;
  const ease = 'cubic-bezier(.23,1,.32,1)';
  const glide = still ? 'auto' : 'smooth';

  // Reveals: things that enter together follow one another.
  const show = new IntersectionObserver((entries) => {
    let n = 0;
    for (const e of entries) {
      if (!e.isIntersecting) continue;
      e.target.style.setProperty('--d', `${Math.min(n++, 6) * 65}ms`);
      e.target.classList.add('in');
      show.unobserve(e.target);
    }
  }, { rootMargin: '0px 0px -10% 0px' });
  $$('.rv').forEach((el) => show.observe(el));
  const head = $('.contact-copy');
  if (head) show.observe(head);

  // Header: transparent at the top, a paper bar when scrolling back up.
  const top = $('[data-top]');
  let last = scrollY;
  // Parallax reads positions once per layout and only writes transforms.
  const layers = still ? [] : [
    ...$$('[data-depth]').map((el) => ({ el, k: +el.dataset.depth })),
    ...$$('[data-plx]').map((el) => ({ el, k: +el.dataset.plx, mid: true })),
  ];
  const car = still ? null : $('.drive');
  let carBox;
  const measure = () => {
    for (const l of layers) {
      const r = (l.el.closest('[data-plx-root]') || l.el.parentElement).getBoundingClientRect();
      l.y = r.top + scrollY; l.h = r.height;
    }
    if (car) { const r = car.parentElement.getBoundingClientRect(); carBox = { y: r.top + scrollY, h: r.height }; }
  };
  const frame = () => {
    queued = false;
    const y = scrollY, vh = innerHeight;
    top.classList.toggle('pin', y > 90 && !top.classList.contains('open'));
    if (Math.abs(y - last) > 6) { top.classList.toggle('up', y > last && y > 260); last = y; }
    for (const l of layers) {
      if (y + vh < l.y - 200 || y > l.y + l.h + 200) continue;
      const from = l.y < vh ? 0 : l.y + l.h / 2 - vh / 2;
      l.el.style.translate = `0 ${((y - from) * l.k).toFixed(1)}px`;
    }
    if (car && y + vh > carBox.y && y < carBox.y + carBox.h) {
      const p = Math.min(1, Math.max(0, (y + vh - carBox.y) / (carBox.h * .95)));
      car.style.transform = `translateX(${((1 - (1 - (1 - p) ** 2)) * -105).toFixed(2)}%)`;
    }
  };
  let queued = false;
  const queue = () => { if (!queued) { queued = true; requestAnimationFrame(frame); } };
  const relayout = () => { measure(); queue(); };
  addEventListener('scroll', queue, { passive: true });
  addEventListener('resize', relayout);
  addEventListener('load', relayout);
  new ResizeObserver(relayout).observe(document.body);
  measure(); frame();

  // Menu
  const burger = $('.burger'), menu = $('#menu');
  const setMenu = (open) => {
    menu.hidden = !open;
    top.classList.toggle('open', open);
    burger.setAttribute('aria-expanded', open);
    burger.firstElementChild.textContent = open ? 'Close' : 'Menu';
    document.documentElement.style.overflow = open ? 'hidden' : '';
    $('#main').inert = open;
    frame();
  };
  burger.addEventListener('click', () => setMenu(menu.hidden));
  menu.addEventListener('click', (e) => { if (e.target.closest('a')) setMenu(false); });
  addEventListener('keydown', (e) => { if (e.key === 'Escape' && !menu.hidden) { setMenu(false); burger.focus(); } });
  matchMedia('(min-width: 901px)').addEventListener('change', (e) => { if (e.matches && !menu.hidden) setMenu(false); });

  // Horizontal tracks: native scrolling plus mouse drag with a flick.
  const dragScroll = (track, page) => {
    if (!fine) return;
    let x0, s0, t0, id = null, moved = false;
    track.addEventListener('pointerdown', (e) => {
      if (e.pointerType !== 'mouse' || e.button || id !== null) return;
      id = e.pointerId; x0 = e.clientX; s0 = track.scrollLeft; t0 = performance.now(); moved = false;
    });
    track.addEventListener('pointermove', (e) => {
      if (e.pointerId !== id) return;
      if (!moved && Math.abs(e.clientX - x0) > 4) { moved = true; track.setPointerCapture(id); track.classList.add('drag'); }
      if (moved) track.scrollLeft = s0 - (e.clientX - x0);
    });
    const end = (e) => {
      if (e.pointerId !== id) return;
      id = null;
      if (!moved) return;
      const dx = e.clientX - x0, v = dx / (performance.now() - t0), w = page();
      let to = Math.round(track.scrollLeft / w);
      if (Math.abs(v) > .25) to = Math.round(s0 / w) - Math.sign(dx);
      track.scrollTo({ left: to * w, behavior: glide });
      setTimeout(() => track.classList.remove('drag'), still ? 0 : 420);
    };
    track.addEventListener('pointerup', end);
    track.addEventListener('pointercancel', end);
    track.addEventListener('click', (e) => { if (moved) { e.preventDefault(); e.stopPropagation(); moved = false; } }, true);
  };
  const pager = (track, buttons, count, onChange) => {
    let at = -1;
    const width = () => track.clientWidth || 1;
    const sync = () => {
      const i = Math.min(count() - 1, Math.max(0, Math.round(track.scrollLeft / width())));
      if (i === at) return;
      at = i;
      onChange(i);
      for (const b of buttons) b.disabled = +b.dataset.dir < 0 ? i === 0 : i === count() - 1;
    };
    track.addEventListener('scroll', sync, { passive: true });
    const go = (d) => track.scrollTo({ left: Math.max(0, Math.min(count() - 1, at + d)) * width(), behavior: glide });
    for (const b of buttons) b.addEventListener('click', () => go(+b.dataset.dir));
    sync();
    return { go, sync, reset: () => { at = -1; sync(); } };
  };

  // Phone decks
  for (const deck of $$('[data-deck]')) {
    const track = $('.track', deck), cap = $('.deck-cap', deck);
    const names = JSON.parse($('script', deck).textContent);
    if (!cap) continue;
    pager(track, $$('.round', deck), () => names.length, (i) => {
      cap.firstElementChild.textContent = names[i];
      cap.lastElementChild.textContent = `${i + 1} / ${names.length}`;
    });
    dragScroll(track, () => track.clientWidth);
  }

  // Gomla: the scan line sweeps while the face is on screen, and follows the
  // pointer when there is one.
  const face = $('[data-scan]');
  if (face) {
    const beam = $('.beam', face), box = $('.brackets', face);
    new IntersectionObserver(([e]) => face.classList.toggle('live', e.isIntersecting)).observe(face);
    if (fine && !still) {
      face.addEventListener('pointermove', (e) => {
        const r = box.getBoundingClientRect();
        beam.classList.add('hand');
        beam.style.transform = `translateY(${Math.max(0, Math.min(100, (e.clientY - r.top) / r.height * 100))}%)`;
      });
      face.addEventListener('pointerleave', () => { beam.classList.remove('hand'); beam.style.transform = ''; });
    }
  }

  // Hero: the collage pieces can be picked up and moved.
  if (fine) for (const el of $$('.collage .grab')) {
    let x = 0, y = 0, sx, sy, id = null;
    el.addEventListener('pointerdown', (e) => {
      if (id !== null || e.button) return;
      id = e.pointerId; el.setPointerCapture(id); sx = e.clientX - x; sy = e.clientY - y;
      el.classList.add('held'); el.style.scale = '1.03'; e.preventDefault();
    });
    el.addEventListener('pointermove', (e) => {
      if (e.pointerId !== id) return;
      x = e.clientX - sx; y = e.clientY - sy;
      const turn = parseFloat(getComputedStyle(el.parentElement).rotate) * Math.PI / 180 || 0;
      el.style.translate = `${x * Math.cos(turn) + y * Math.sin(turn)}px ${y * Math.cos(turn) - x * Math.sin(turn)}px`;
    });
    const drop = (e) => { if (e.pointerId === id) { id = null; el.classList.remove('held'); el.style.scale = ''; } };
    el.addEventListener('pointerup', drop);
    el.addEventListener('pointercancel', drop);
  }

  // Case study walkthrough: the phone changes with the step being read, and
  // the new screen wipes in from the side the reader is moving towards.
  const walk = $('[data-walk]');
  if (walk) {
    const steps = $$('.step', walk), screens = $$('.walk-stage img', walk);
    let at = 0;
    steps[0].classList.add('on');
    const watch = new IntersectionObserver((entries) => {
      for (const e of entries) {
        if (!e.isIntersecting) continue;
        const i = steps.indexOf(e.target);
        if (i === at) continue;
        const from = i > at ? 'inset(100% 0 0 0)' : 'inset(0 0 100% 0)';
        steps[at].classList.remove('on'); steps[i].classList.add('on');
        const old = screens[at], next = screens[i];
        screens.forEach((s) => { s.style.zIndex = s === next ? 2 : s === old ? 1 : 0; s.classList.toggle('on', s === next || s === old); });
        at = i;
        const done = () => { if (at === i) old.classList.remove('on'); };
        if (still) done();
        else next.animate([{ clipPath: from }, { clipPath: 'inset(0)' }], { duration: 520, easing: ease }).finished.then(done, () => {});
      }
    }, { rootMargin: '-49% 0px -49% 0px' });
    if (matchMedia('(min-width: 901px)').matches) steps.forEach((s) => watch.observe(s));
  }

  // Gallery rail and lightbox
  const gal = $('[data-gal]'), box = $('dialog.box');
  if (gal && box) {
    const rail = $('.rail', gal), items = $$('[data-open]', gal), nav = $$('.gal-n .round', gal);
    const stepW = () => items.length > 1 ? items[1].getBoundingClientRect().left - items[0].getBoundingClientRect().left : rail.clientWidth;
    const edge = () => {
      const max = rail.scrollWidth - rail.clientWidth;
      nav[0].disabled = rail.scrollLeft < 8; nav[1].disabled = rail.scrollLeft > max - 8;
      $('.gal-n', gal).style.visibility = max < 8 ? 'hidden' : '';
    };
    nav.forEach((b) => b.addEventListener('click', () => rail.scrollBy({ left: b.dataset.dir * stepW() * 2, behavior: glide })));
    rail.addEventListener('scroll', edge, { passive: true });
    addEventListener('resize', edge); edge();
    dragScroll(rail, stepW);

    const track = $('.box-t', box), cap = $('.box-c', box);
    let page, opener;
    const open = (i) => {
      if (!track.children.length) {
        for (const b of items) {
          const cell = document.createElement('div'), img = new Image(), src = $('img', b);
          img.src = src.src; img.alt = src.alt; img.draggable = false;
          cell.append(img); track.append(cell);
        }
        page = pager(track, $$('[data-dir]', box), () => items.length, (n) => { cap.textContent = `${items[n].nextElementSibling.textContent}, ${n + 1} of ${items.length}`; });
        dragScroll(track, () => track.clientWidth);
      }
      opener = items[i];
      box.showModal();
      document.documentElement.style.overflow = 'hidden';
      track.scrollTo({ left: i * track.clientWidth, behavior: 'instant' });
      page.reset();
      track.focus({ preventScroll: true });
    };
    items.forEach((b, i) => b.addEventListener('click', () => open(i)));
    $('.box-x', box).addEventListener('click', () => box.close());
    track.addEventListener('click', (e) => { if (e.target.tagName !== 'IMG') box.close(); });
    box.addEventListener('close', () => { document.documentElement.style.overflow = ''; opener?.focus({ preventScroll: true }); });
    box.addEventListener('keydown', (e) => {
      const d = { ArrowLeft: -1, ArrowRight: 1 }[e.key];
      if (d) { e.preventDefault(); page.go(d); }
    });
  }

  // DrugZa's screen recording: plays while on screen, with a pause control.
  const film = $('[data-video]'), play = $('[data-play]');
  if (film) {
    let paused = still;
    const label = () => { play.textContent = film.paused ? '▶' : '❚❚'; play.setAttribute('aria-label', film.paused ? 'Play the recording' : 'Pause the recording'); };
    film.addEventListener('play', label); film.addEventListener('pause', label); label();
    new IntersectionObserver(([e]) => { if (e.isIntersecting && !paused) film.play().catch(() => {}); else film.pause(); }).observe(film);
    play.addEventListener('click', () => { paused = !film.paused; if (paused) film.pause(); else film.play().catch(() => {}); });
  }

  for (const btn of $$('[data-copy]')) btn.addEventListener('click', async () => {
    try { await navigator.clipboard.writeText(btn.dataset.copy); btn.textContent = 'Copied'; }
    catch { btn.textContent = 'Press ⌘C'; }
    setTimeout(() => { btn.textContent = 'Copy'; }, 1600);
  });

  // Contact form: Web3Forms, as before. Errors keep what was typed.
  const form = $('form.note');
  form?.addEventListener('submit', async (e) => {
    e.preventDefault();
    const send = $('button[type=submit]', form), status = $('.status', form);
    if (!form.reportValidity()) return;
    const data = new FormData(form);
    send.disabled = true;
    status.className = 'status';
    status.textContent = 'Sending…';
    try {
      const res = await fetch('https://api.web3forms.com/submit', {
        method: 'POST',
        headers: { 'Content-Type': 'application/json', Accept: 'application/json' },
        body: JSON.stringify({
          access_key: form.dataset.key,
          subject: 'Portfolio Contact: ' + data.get('name'),
          from_name: data.get('name'),
          from_email: data.get('email'),
          message: data.get('message'),
          to: form.dataset.to,
        }),
      });
      const body = await res.json().catch(() => ({}));
      if (!res.ok || !body.success) throw new Error(body.message || 'not sent');
      form.reset();
      status.textContent = 'Sent. I’ll get back to you soon.';
    } catch {
      status.className = 'status err';
      status.textContent = 'That didn’t send. Please try again, or email me directly.';
    } finally { send.disabled = false; }
  });
})();
