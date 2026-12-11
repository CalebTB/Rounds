{
  const calm = matchMedia('(prefers-reduced-motion: reduce)').matches;
  const $ = (s, el = document) => el.querySelector(s);
  const $$ = (s, el = document) => [...el.querySelectorAll(s)];

  // Each phone's screens and pops share one box, so a pop's place is a share of the screen it sits on.
  $$('.phone').forEach((ph) => {
    const box = document.createElement('div'); box.className = 'screen-box';
    box.append(...ph.childNodes); ph.append(box);
  });
  $$('.pop').forEach((p) => {
    const [x1, y1, x2, y2] = p.dataset.box.split(' ').map(Number);
    p.style.setProperty('--l', `${(x1 / 1320) * 100}%`); p.style.setProperty('--t', `${(y1 / 2868) * 100}%`);
    p.style.setProperty('--w', `${((x2 - x1) / 1320) * 100}%`); p.style.setProperty('--h', `${((y2 - y1) / 2868) * 100}%`);
  });

  // The logo's lens, sized to whatever the circles are on this screen
  const lensPath = (D, d) => { const r = D / 2; const c = D / 2; const h = Math.sqrt(r * r - d * d); return `"M${c} ${c - h} A${r} ${r} 0 0 1 ${c} ${c + h} A${r} ${r} 0 0 1 ${c} ${c - h} Z"`; };
  const sizeLens = () => {
    const hl = $('.hero-art .lens'); const D = hl.offsetWidth;
    hl.style.setProperty('--lens-path', lensPath(D, D * 0.29));
    const ml = $('.m-lens'); const M = ml.offsetWidth;
    ml.style.setProperty('--meet-path', lensPath(M, M * 0.206));
  };

  // The tour: where you are in it picks the step; how far into the step lifts the pop.
  const tour = $('.tour'); const art = $('.tour-art');
  const steps = $$('.step-text'); const N = steps.length;
  tour.style.setProperty('--steps', N);
  const screens = $$('.tour-phone img.screen'); const pops = $$('.tour-phone .pop'); const marks = $$('.tour-steps li');
  const hero = $('.hero');
  let now = -1;
  const setStep = (s) => {
    if (s === now) return; now = s;
    art.dataset.now = s;
    const mark = (el, i) => { el.classList.toggle('is-now', i === s); el.classList.toggle('is-past', i < s); };
    steps.forEach((el) => mark(el, +el.dataset.step));
    screens.forEach((el) => mark(el, +el.dataset.step));
    pops.forEach((el) => mark(el, +el.dataset.step));
    marks.forEach((el, i) => mark(el, i));
  };
  const ease = (t) => t * t * (3 - 2 * t);
  let ticking = false;
  const frame = () => {
    ticking = false;
    const vh = innerHeight;
    const r = tour.getBoundingClientRect();
    const span = r.height - vh;
    const p = Math.max(0, Math.min(0.9999, -r.top / span));
    const at = p * N; const s = Math.floor(at); const local = at - s;
    setStep(s);
    pops.forEach((el) => {
      if (+el.dataset.step !== s) return;
      const delay = el.dataset.i ? 0.15 : 0;
      el.style.setProperty('--lift', calm ? 1 : ease(Math.max(0, Math.min(1, (local - 0.05 - delay) / 0.3))).toFixed(3));
    });
    if (!calm) art.style.setProperty('--drift', (local - 0.5).toFixed(3));
    const h = hero.getBoundingClientRect();
    if (!calm) hero.style.setProperty('--apart', Math.max(0, Math.min(1, -h.top / h.height)).toFixed(3));
  };
  const onScroll = () => { if (!ticking) { ticking = true; requestAnimationFrame(frame); } };
  addEventListener('scroll', onScroll, { passive: true });
  addEventListener('resize', () => { sizeLens(); onScroll(); });
  sizeLens(); frame();

  // The closing circles meet once they come into view.
  const closing = $('.closing');
  const meet = new IntersectionObserver(([e]) => { if (e.isIntersecting) { closing.classList.add('is-in'); meet.disconnect(); } }, { threshold: 0.45 });
  meet.observe(closing);
}
