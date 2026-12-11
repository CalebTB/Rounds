{
  const calm = matchMedia('(prefers-reduced-motion: reduce)').matches;
  const $ = (s, el = document) => el.querySelector(s);
  const $$ = (s, el = document) => [...el.querySelectorAll(s)];
  const wait = (ms) => new Promise((r) => setTimeout(r, calm ? 0 : ms));
  const esc = (s) => String(s).replace(/[&<>"']/g, (c) => ({ '&': '&amp;', '<': '&lt;', '>': '&gt;', '"': '&quot;', "'": '&#39;' }[c]));
  // The sample group from the app's own screenshots
  const WHO = { Jordan: 'var(--sunny)', Alex: 'var(--mint)', Riley: 'var(--coral)', Morgan: 'var(--text-muted)', Casey: 'var(--lavender)', Taylor: 'var(--sunny-ink)' };
  const bubble = (who, text, still) => {
    const b = document.createElement('div');
    b.className = `bub${still ? '' : ' pop-in'}${who === 'me' ? ' me' : ''}`;
    if (who !== 'me') b.style.setProperty('--who', WHO[who] || 'var(--text-muted)');
    b.innerHTML = who === 'me' ? esc(text) : `<b>${esc(who)}</b>${esc(text)}`;
    return b;
  };
  const typing = () => { const t = document.createElement('div'); t.className = 'typing'; t.innerHTML = '<i></i><i></i><i></i>'; return t; };

  // The sweep: every bubble flies into the target and shrinks away.
  const sweep = async (bubbles, target) => {
    if (calm || !bubbles.length) return;
    const t = target.getBoundingClientRect();
    const tx = t.left + t.width / 2; const ty = t.top + t.height / 2;
    await Promise.all(bubbles.map((b, i) => {
      const r = b.getBoundingClientRect();
      return b.animate([{ transform: 'none', opacity: 1 }, { transform: `translate(${tx - (r.left + r.width / 2)}px, ${ty - (r.top + r.height / 2)}px) scale(0.15)`, opacity: 0 }],
        { duration: 560, delay: (bubbles.length - 1 - i) * 50, easing: 'cubic-bezier(.65,0,.35,1)', fill: 'forwards' }).finished;
    }));
  };

  // Pops sit exactly on their part of the screen
  $$('.phone').forEach((ph) => { const box = document.createElement('div'); box.className = 'screen-box'; box.append(...ph.childNodes); ph.append(box); });
  $$('.pop').forEach((p) => {
    const [x1, y1, x2, y2] = p.dataset.box.split(' ').map(Number);
    p.style.setProperty('--l', `${(x1 / 1320) * 100}%`); p.style.setProperty('--t', `${(y1 / 2868) * 100}%`);
    p.style.setProperty('--w', `${((x2 - x1) / 1320) * 100}%`); p.style.setProperty('--h', `${((y2 - y1) / 2868) * 100}%`);
  });

  /* ---------- Hero: the thread runs, sweeps into the logo, rests, and starts again ---------- */
  const HERO = [['Alex', 'ok cabin weekend. when'], ['Riley', 'any friday but the 22nd'], ['Morgan', 'who has the cabin link'], ['Casey', 'wait when is alex’s birthday'], ['Taylor', 'i paid you cash remember'], ['Jordan', 'you did not'], ['Riley', 'is anyone bringing rolls'], ['Casey', 'scroll up, i answered that'], ['Morgan', 'i’m not scrolling up 400 messages'], ['Alex', 'so the 22nd?'], ['Riley', 'i literally just said']];
  const pc = $('.phone-chat'); const pcLog = $('.pc-log'); const unread = $('[data-unread]');
  $$('.mini', pc).forEach((m, i) => m.style.setProperty('--i', i));
  let heroOn = true; let heroRun = 0;
  const heroLoop = async () => {
    const id = ++heroRun;
    const live = () => heroOn && id === heroRun;
    pc.classList.remove('is-done'); pcLog.innerHTML = ''; let count = 12; unread.textContent = count;
    if (calm) { HERO.slice(0, 6).forEach(([w, t]) => pcLog.append(bubble(w, t, true))); await wait(0); pc.classList.add('is-done'); unread.textContent = '0'; return; }
    for (let i = 0; i < 3; i++) pcLog.append(bubble(...HERO[i], true));
    for (const [w, t] of HERO.slice(3)) {
      await wait(650); if (!live()) return;
      pcLog.append(bubble(w, t)); unread.textContent = ++count;
      while (pcLog.children.length > 9) pcLog.firstElementChild.remove();
    }
    await wait(700); if (!live()) return;
    await sweep($$('.bub', pcLog), $('.pc-mark'));
    if (!live()) return;
    pc.classList.add('is-done'); unread.textContent = '0';
    await wait(5200); if (live()) heroLoop();
  };
  // The loop only runs while the hero is on screen.
  const heroWatch = new IntersectionObserver(([e]) => {
    if (e.isIntersecting && !heroOn) { heroOn = true; heroLoop(); }
    if (!e.isIntersecting) { heroOn = false; heroRun++; }
  }, { threshold: 0.2 });
  heroWatch.observe(pc);
  heroLoop();

  /* ---------- The threads ---------- */
  const CHATS = {
    plans: [['Alex', 'ok cabin weekend. when'], ['Riley', 'any friday but the 22nd'], ['Morgan', 'wait which cabin'], ['Taylor', 'the lake one'], ['Casey', 'i can do the 22nd??'], ['Alex', 'so the 22nd?'], ['Riley', 'i literally just said'], ['me', 'can someone make a poll']],
    bday: [['Morgan', 'wait when is alex’s birthday'], ['Taylor', 'it was yesterday??'], ['Riley', 'no it’s next week'], ['Casey', 'it’s the 16th'], ['Morgan', 'of which month'], ['me', 'it’s in rounds. dec 16']],
    bring: [['Jordan', 'friendsgiving at mine, saturday at 5'], ['Riley', 'i’ll bring mashed potatoes'], ['Casey', 'also bringing mashed potatoes'], ['Morgan', 'same actually'], ['Taylor', 'so 3 mashed potatoes and no rolls'], ['me', 'ok. bring list']],
    money: [['Jordan', 'did everyone venmo me for game night'], ['Morgan', 'how much was it again'], ['Casey', '$60? or 40'], ['Taylor', 'i paid you cash remember'], ['Jordan', 'you did not'], ['me', 'let rounds do the math']],
    who: [['Riley', 'can i bring my roommate? she’s not in here'], ['Alex', 'just add her'], ['Riley', 'to THIS chat? no'], ['Morgan', 'also don’t tell the others but i got 4 concert tickets'], ['Morgan', 'wait'], ['Morgan', 'wrong chat']],
    santa: [['Casey', 'secret santa this year?'], ['Jordan', 'who’s drawing names'], ['Morgan', 'last year taylor drew taylor'], ['Taylor', 'that was ONE time'], ['Riley', 'and then told everyone'], ['me', 'letting rounds draw']],
  };
  const threads = $$('.thread');
  const done = new Set();
  const tallyDots = $('.tally-dots'); const tallyText = $('[data-tally]');
  tallyDots.innerHTML = threads.map(() => '<i></i>').join('');
  const drawTally = () => {
    $$('i', tallyDots).forEach((d, i) => d.classList.toggle('is-done', done.has(threads[i].dataset.thread)));
    const n = done.size;
    tallyText.textContent = n === threads.length ? 'All rounded up' : n ? `${n} of ${threads.length} rounded up` : `${threads.length} threads to round up`;
    $('.tally').classList.toggle('is-all', n === threads.length);
  };
  drawTally();

  const finish = (th) => {
    const log = $('.chat-log', th); const n = CHATS[th.dataset.thread].length;
    log.innerHTML = `<span class="swept settle-in"><svg class="mark"><use href="#mark"></use></svg>${n} messages, rounded up</span><span class="stack-ghost"></span><span class="stack-ghost"></span>`;
    th.classList.add('is-swept');
    done.add(th.dataset.thread); drawTally();
  };
  const play = async (th) => {
    const log = $('.chat-log', th);
    const lines = CHATS[th.dataset.thread];
    if (calm) { finish(th); return; }
    for (const [w, t] of lines) {
      if (w !== 'me') { const ty = typing(); log.append(ty); await wait(380); ty.remove(); }
      log.append(bubble(w, t));
      await wait(280);
    }
    await wait(650);
    await sweep($$('.bub', log), $('.shot', th));
    finish(th);
  };
  const seen = new IntersectionObserver((entries) => entries.forEach((e) => {
    if (!e.isIntersecting) return;
    seen.unobserve(e.target);
    play(e.target);
  }), { threshold: 0.3 });
  threads.forEach((th) => seen.observe(th));

  const once = (el, cls, threshold) => { const o = new IntersectionObserver(([e]) => { if (e.isIntersecting) { el.classList.add(cls); o.disconnect(); } }, { threshold }); o.observe(el); };
  once($('[data-finale]'), 'is-in', 0.45);
  once($('.closing'), 'is-in', 0.4);

  const top = $('.top');
  const onTop = () => top.classList.toggle('is-scrolled', scrollY > 8);
  addEventListener('scroll', onTop, { passive: true }); onTop();
}
