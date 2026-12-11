{
  const calm = matchMedia('(prefers-reduced-motion: reduce)').matches;
  const $ = (s, el = document) => el.querySelector(s);
  const $$ = (s, el = document) => [...el.querySelectorAll(s)];
  const wait = (ms) => new Promise((r) => setTimeout(r, calm ? 0 : ms));
  const esc = (s) => String(s).replace(/[&<>"']/g, (c) => ({ '&': '&amp;', '<': '&lt;', '>': '&gt;', '"': '&quot;', "'": '&#39;' }[c]));
  const COL = { Jordan: ['av-plum', 'var(--text-muted)'], Priya: ['av-sunny', 'var(--sunny)'], Sam: ['av-mint', 'var(--mint)'], Marcus: ['av-lav', 'var(--coral-ink)'], Ava: ['av-coral', 'var(--coral)'], You: ['av-coral', 'var(--coral)'] };
  const av = (n, cls = '') => `<span class="avatar ${(COL[n] || ['av-lav'])[0]} ${cls}" aria-hidden="true">${esc(n[0])}</span>`;
  const bubble = (who, text) => {
    const b = document.createElement('div');
    b.className = `bub pop-in${who === 'me' ? ' me' : ''}`;
    if (who !== 'me') b.style.setProperty('--who', (COL[who] || [])[1]);
    b.innerHTML = who === 'me' ? esc(text) : `<b>${esc(who)}</b>${esc(text)}`;
    return b;
  };
  const typing = () => { const t = document.createElement('div'); t.className = 'typing'; t.innerHTML = '<i></i><i></i><i></i>'; return t; };

  // The sweep: every bubble flies into the target and shrinks away.
  const sweep = async (bubbles, target) => {
    if (calm || !bubbles.length) return;
    const t = target.getBoundingClientRect();
    const tx = t.left + t.width / 2; const ty = t.top + Math.min(t.height / 2, 120);
    const runs = bubbles.map((b, i) => {
      const r = b.getBoundingClientRect();
      return b.animate([{ transform: 'none', opacity: 1 }, { transform: `translate(${tx - (r.left + r.width / 2)}px, ${ty - (r.top + r.height / 2)}px) scale(0.15)`, opacity: 0 }],
        { duration: 520, delay: (bubbles.length - 1 - i) * 45, easing: 'cubic-bezier(.65,0,.35,1)', fill: 'forwards' }).finished;
    });
    await Promise.all(runs);
  };

  /* ---------- Hero: the endless thread, and the button that rounds it up ---------- */
  const HERO = [['Jordan', 'ok cabin weekend. when'], ['Priya', 'any weekend but the 23rd'], ['Sam', 'who has the airbnb link'], ['Ava', 'wait is priya’s birthday soon'], ['Marcus', 'i paid you cash remember'], ['Jordan', 'you did not'], ['Sam', 'is anyone bringing ice'], ['Priya', 'can i bring my roommate'], ['Ava', 'scroll up, i answered that'], ['Marcus', 'i’m not scrolling up 400 messages'], ['Jordan', 'so the 23rd?'], ['Priya', 'i literally just said']];
  const pc = $('.phone-chat'); const pcLog = $('.pc-log'); const unread = $('[data-unread]');
  $$('.mini', pc).forEach((m, i) => m.style.setProperty('--i', i));
  let hi = 0; let heroTimer = 0; let heroDone = false; let count = 12;
  const heroTick = () => {
    if (heroDone) return;
    const [w, t] = HERO[hi++ % HERO.length];
    pcLog.append(bubble(w, t));
    while (pcLog.children.length > 9) pcLog.firstElementChild.remove();
    unread.textContent = ++count;
    heroTimer = setTimeout(heroTick, calm ? 2200 : 1300);
  };
  for (let i = 0; i < 5; i++) { const [w, t] = HERO[hi++]; const b = bubble(w, t); b.classList.remove('pop-in'); pcLog.append(b); }
  heroTimer = setTimeout(heroTick, 900);
  const roundBtn = $('[data-roundup]');
  roundBtn.addEventListener('click', async () => {
    if (heroDone) {
      heroDone = false; pc.classList.remove('is-done'); pcLog.innerHTML = ''; count = 12; unread.textContent = count;
      roundBtn.textContent = 'Round it up'; heroTick(); return;
    }
    heroDone = true; clearTimeout(heroTimer); roundBtn.disabled = true;
    // On a phone the chat sits under the button: bring it into view before it sweeps.
    const r = pc.getBoundingClientRect();
    if (r.top > innerHeight - 160 || r.bottom < 80) { pc.scrollIntoView({ behavior: calm ? 'auto' : 'smooth', block: 'center' }); await wait(600); }
    await sweep($$('.bub', pcLog), pc);
    pc.classList.add('is-done'); unread.textContent = '0';
    roundBtn.disabled = false; roundBtn.textContent = 'Mess it up again';
  });

  /* ---------- The threads ---------- */
  const CHATS = {
    plans: [['Jordan', 'ok cabin weekend. when'], ['Priya', 'any weekend but the 23rd'], ['Sam', 'wait which cabin'], ['Marcus', 'the one with the hot tub'], ['Ava', 'i can do the 23rd??'], ['Jordan', 'so the 23rd?'], ['Priya', 'i literally just said'], ['me', 'can someone make a poll']],
    bday: [['Marcus', 'wait is it priya’s birthday today'], ['Ava', 'it was yesterday'], ['Sam', 'oh no'], ['Marcus', 'why did nobody say anything'], ['Jordan', 'we thought you knew'], ['me', 'putting everyone’s birthday in rounds']],
    bring: [['Jordan', 'is anyone bringing ice or'], ['Sam', 'i’ll bring chips'], ['Ava', 'also bringing chips'], ['Marcus', 'me too actually'], ['Priya', 'so 3 chips and no ice'], ['me', 'ok. bring list']],
    money: [['Jordan', 'did everyone venmo me for the cabin'], ['Sam', 'how much was it again'], ['Ava', '$140? or 120'], ['Marcus', 'i paid you cash remember'], ['Jordan', 'you did not'], ['me', 'let rounds do the math']],
    who: [['Priya', 'can i bring my roommate? she’s not in here'], ['Sam', 'just add her'], ['Priya', 'to THIS chat? no'], ['Marcus', 'also don’t tell the others but i got 4 concert tickets'], ['Marcus', 'wait'], ['Marcus', 'wrong chat']],
    santa: [['Ava', 'secret santa this year?'], ['Jordan', 'who’s drawing names'], ['Sam', 'last year marcus drew himself'], ['Marcus', 'that was ONE time'], ['Priya', 'and then told everyone who he had'], ['me', 'letting rounds draw']],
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

  const runs = new Map();
  const finish = (th) => {
    runs.set(th, (runs.get(th) || 0) + 1);
    const log = $('.chat-log', th); const n = CHATS[th.dataset.thread].length;
    log.innerHTML = `<span class="swept settle-in"><svg class="mark"><use href="#mark"></use></svg>${n} messages, rounded up</span><span class="stack-ghost"></span><span class="stack-ghost"></span>`;
    th.classList.add('is-swept');
    done.add(th.dataset.thread); drawTally();
  };
  const play = async (th) => {
    const id = (runs.get(th) || 0) + 1; runs.set(th, id);
    const live = () => runs.get(th) === id;
    th.classList.remove('is-swept');
    const log = $('.chat-log', th); log.innerHTML = '';
    for (const [w, t] of CHATS[th.dataset.thread]) {
      if (w !== 'me') { const ty = typing(); log.append(ty); await wait(380); ty.remove(); }
      if (!live()) return;
      log.append(bubble(w, t));
      await wait(260);
      if (!live()) return;
    }
    await wait(650);
    if (!live()) return;
    await sweep($$('.bub', log), $('.rcard', th));
    if (live()) finish(th);
  };
  const seen = new IntersectionObserver((entries) => entries.forEach((e) => {
    if (!e.isIntersecting) return;
    seen.unobserve(e.target);
    play(e.target);
  }), { threshold: 0.35 });
  threads.forEach((th) => {
    seen.observe(th);
    $('.replay', th).addEventListener('click', () => play(th));
    // Tap a waiting card and it skips straight to the rounded-up card.
    $('.rcard', th).addEventListener('click', () => { if (!th.classList.contains('is-swept')) finish(th); }, true);
  });

  /* Plans: the poll that becomes the event */
  const pl = $('[data-card="plans"]');
  const DAYS = [{ dow: 'Sat', day: 9, who: ['Jordan', 'Sam'] }, { dow: 'Sat', day: 16, who: ['Priya', 'Marcus', 'Jordan'] }, { dow: 'Sat', day: 23, who: ['Ava'] }];
  const mine = new Set();
  const drawDays = () => {
    $('.days', pl).innerHTML = DAYS.map((d, i) => {
      const who = d.who.concat(mine.has(i) ? ['You'] : []);
      return `<button type="button" class="dayt" data-d="${i}" aria-pressed="${mine.has(i)}"><span class="caption-strong">${d.dow} · Jan</span><span class="big">${d.day}</span><span class="avatar-stack">${who.map((n) => av(n, 'avatar-xs')).join('')}</span><span class="footnote">${who.length} can</span></button>`;
    }).join('');
    $('[data-pick]', pl).disabled = !mine.size;
    $('[data-poll-note]', pl).textContent = mine.size ? 'The host picks when ready' : 'Tap the days you can do';
  };
  drawDays();
  pl.addEventListener('click', (e) => {
    const d = e.target.closest('.dayt');
    if (d) { const i = +d.dataset.d; mine.has(i) ? mine.delete(i) : mine.add(i); drawDays(); $(`[data-d="${i}"]`, pl).classList.add('pop-in'); return; }
    if (e.target.closest('[data-pick]')) {
      const c = DAYS.map((x, i) => x.who.length + (mine.has(i) ? 1 : 0)); const pick = c.indexOf(Math.max(...c));
      $('[data-ev-day]', pl).textContent = DAYS[pick].day; pl.classList.add('is-picked');
      const ev = $('.event', pl); ev.hidden = false; ev.classList.remove('settle-in'); void ev.offsetWidth; ev.classList.add('settle-in'); return;
    }
    const r = e.target.closest('[data-rsvp]');
    if (r) { $$('[data-rsvp]', pl).forEach((b) => b.setAttribute('aria-pressed', String(b === r))); return; }
    if (e.target.closest('[data-repoll]')) { pl.classList.remove('is-picked'); $('.event', pl).hidden = true; $$('[data-rsvp]', pl).forEach((b) => b.removeAttribute('aria-pressed')); }
  });

  /* Birthdays */
  const bd = $('[data-card="bday"]');
  const TODAY = new Date(2027, 2, 6);
  const BD = [['Priya', 2, 13], ['Sam', 4, 2], ['Jordan', 6, 9], ['Ava', 8, 21], ['Marcus', 10, 30], ['You', 0, 28]].map(([n, m, d]) => {
    let at = new Date(2027, m, d); if (at < TODAY) at = new Date(2028, m, d);
    return { n, at, days: Math.round((at - TODAY) / 864e5) };
  }).sort((a, b) => a.days - b.days);
  $('.btiles', bd).innerHTML = BD.map((b, i) => `<button type="button" class="bt" data-b="${i}" aria-pressed="${i === 0}">${av(b.n)}<span>${esc(b.n)}</span><span>${b.at.toLocaleDateString('en-US', { month: 'short', day: 'numeric' })}</span></button>`).join('');
  let countAnim = 0;
  const showBday = (i) => {
    const b = BD[i];
    $$('.bt', bd).forEach((x) => x.setAttribute('aria-pressed', String(+x.dataset.b === i)));
    const whose = b.n === 'You' ? 'your birthday' : `${b.n}’s birthday`;
    $('[data-count-who]', bd).textContent = `${b.days === 1 ? 'day' : 'days'} until ${whose}`;
    $('[data-count-when]', bd).textContent = b.at.toLocaleDateString('en-US', { weekday: 'long', month: 'long', day: 'numeric' });
    const el = $('[data-count]', bd); const from = +el.textContent || 0; const to = b.days; const t0 = performance.now();
    cancelAnimationFrame(countAnim);
    if (calm) { el.textContent = to; return; }
    const step = (t) => { const k = Math.min(1, (t - t0) / 450); el.textContent = Math.round(from + (to - from) * (1 - (1 - k) ** 3)); if (k < 1) countAnim = requestAnimationFrame(step); };
    countAnim = requestAnimationFrame(step);
  };
  bd.addEventListener('click', (e) => { const t = e.target.closest('.bt'); if (t) showBday(+t.dataset.b); });

  /* Bring list */
  const br = $('[data-card="bring"]');
  const ITEMS = [['Turkey', 'Jordan'], ['Chips', 'Sam'], ['Ice', ''], ['Cranberry sauce', ''], ['Pumpkin pie', 'Ava']];
  const drawBring = (pop, grow) => {
    $('.bring-rows', br).innerHTML = ITEMS.map(([item, who], i) => `<div class="row${grow === i ? ' grow' : ''}"><span class="body-strong">${esc(item)}</span>${who === 'You'
      ? `<span class="claimer${pop === i ? ' pop-in' : ''}">${av('You')}You <button type="button" class="link-btn" data-undo="${i}">Undo</button></span>`
      : who ? `<span class="claimer">${av(who)}${esc(who)}</span>` : `<button type="button" class="btn btn-sm btn-quiet" data-claim="${i}">Claim</button>`}</div>`).join('');
    const left = ITEMS.filter((x) => !x[1]).length;
    $('[data-bring-note]', br).textContent = left ? `${left} left to claim` : 'Everything’s claimed';
  };
  drawBring();
  br.addEventListener('click', (e) => {
    const c = e.target.closest('[data-claim]'); if (c) { ITEMS[+c.dataset.claim][1] = 'You'; drawBring(+c.dataset.claim); return; }
    const u = e.target.closest('[data-undo]'); if (u) { ITEMS[+u.dataset.undo][1] = ''; drawBring(); }
  });
  $('[data-add]', br).addEventListener('submit', (e) => {
    e.preventDefault(); const input = $('#add-in'); const v = input.value.trim(); if (!v) return;
    if (ITEMS.length >= 8) ITEMS.splice(5, 1);
    ITEMS.push([v.slice(0, 28), '']); drawBring(-1, ITEMS.length - 1); input.value = '';
  });

  /* Money */
  const mo = $('[data-card="money"]');
  let paid = '';
  mo.addEventListener('click', (e) => {
    const p = e.target.closest('[data-pay]');
    if (p) {
      paid = paid === p.dataset.pay ? '' : p.dataset.pay;
      $$('[data-pay]', mo).forEach((b) => b.setAttribute('aria-pressed', String(b.dataset.pay === paid)));
      mo.classList.toggle('is-paid', !!paid);
      $('[data-net]', mo).textContent = paid ? 'You’re square' : 'You owe $140';
      $('[data-jline]', mo).textContent = paid ? `Paid with ${paid}` : 'Paid for the cabin';
      $('[data-jamt]', mo).textContent = paid ? '$0' : '$140';
      if (paid) $('[data-net]', mo).animate?.([{ transform: 'scale(0.9)' }, { transform: 'scale(1.06)' }, { transform: 'none' }], { duration: calm ? 1 : 450, easing: 'cubic-bezier(.34,1.56,.64,1)' });
      return;
    }
    const n = e.target.closest('[data-nudge]');
    if (n && !n.disabled) { n.textContent = 'Nudged'; n.disabled = true; n.classList.add('btn-done'); }
  });

  /* Who it's for: a circle, or guests */
  const who = $('[data-card="who"]');
  who.addEventListener('click', (e) => {
    const s = e.target.closest('[data-seg]'); if (!s) return;
    $$('[data-seg]', who).forEach((b) => b.setAttribute('aria-selected', String(b === s)));
    $$('[data-panel]', who).forEach((p) => { p.hidden = p.dataset.panel !== s.dataset.seg; });
  });
  const PEOPLE = ['You', 'Jordan', 'Priya', 'Sam', 'Marcus', 'Ava'];
  const picked = ['You'];
  const ring = $('.ring', who);
  const R = 39; // the group sits round the outside, as a share of the ring's width
  ring.innerHTML = PEOPLE.map((n, i) => { const a = (i / PEOPLE.length) * Math.PI * 2 - Math.PI / 2; return `<button type="button" class="rp" data-p="${n}" aria-pressed="${n === 'You'}"${n === 'You' ? ' disabled' : ''} style="--x:${(Math.cos(a) * R).toFixed(1)}cqw;--y:${(Math.sin(a) * R).toFixed(1)}cqw">${av(n)}<span>${esc(n)}</span></button>`; }).join('');
  ring.style.containerType = 'inline-size';
  const list = (a) => (a.length < 2 ? a.join('') : `${a.slice(0, -1).join(', ')} and ${a[a.length - 1]}`);
  const drawRing = () => {
    picked.forEach((n, k) => { const a = (k / 4) * Math.PI * 2 - Math.PI / 4; const b = $(`[data-p="${n}"]`, ring); b.style.setProperty('--ix', `${(Math.cos(a) * 17).toFixed(1)}cqw`); b.style.setProperty('--iy', `${(Math.sin(a) * 17).toFixed(1)}cqw`); });
    $$('.rp', ring).forEach((b) => b.setAttribute('aria-pressed', String(picked.includes(b.dataset.p))));
    ring.classList.toggle('is-full', picked.length === 4);
    const out = PEOPLE.filter((n) => !picked.includes(n));
    $('[data-circle-line]', who).textContent = picked.length === 4 ? `Only ${list(picked)} see the concert. ${list(out)} never see it.` : `Tap who gets the four concert tickets. ${4 - picked.length} to go.`;
  };
  ring.addEventListener('click', (e) => {
    const b = e.target.closest('.rp'); if (!b || b.disabled) return;
    const n = b.dataset.p; const i = picked.indexOf(n);
    if (i >= 0) picked.splice(i, 1); else if (picked.length < 4) picked.push(n); else return;
    drawRing();
  });
  drawRing();
  // A sample QR: three corner squares and a fixed scatter. It doesn't scan to anything.
  const qr = []; let seed = 11; const rnd = () => (seed = (seed * 16807) % 2147483647) / 2147483647;
  for (let y = 0; y < 29; y++) for (let x = 0; x < 29; x++) { const f = (x < 8 && y < 8) || (x > 20 && y < 8) || (x < 8 && y > 20); if (!f && rnd() > 0.52) qr.push(`<rect x="${x}" y="${y}" width="1" height="1"></rect>`); }
  [[0, 0], [22, 0], [0, 22]].forEach(([x, y]) => qr.push(`<rect x="${x}" y="${y}" width="7" height="7"></rect><rect x="${x + 1}" y="${y + 1}" width="5" height="5" style="fill:#fff"></rect><rect x="${x + 2}" y="${y + 2}" width="3" height="3"></rect>`));
  $('.qr', who).innerHTML = qr.join('');
  const GUESTS = [['Priya', 'host'], ['Sam', ''], ['Jordan', ''], ['Lena', 'guest']];
  const drawGuests = (pop) => { $('.glist', who).innerHTML = GUESTS.map(([n, t], i) => `<span class="gchip${t === 'guest' ? ' is-guest' : ''}${pop === i ? ' pop-in' : ''}">${av(n)}${esc(n)}${t ? ` · ${t}` : ''}</span>`).join(''); };
  drawGuests();
  $('[data-guest]', who).addEventListener('submit', (e) => {
    e.preventDefault(); const input = $('#g-in'); const v = input.value.trim().slice(0, 24) || 'You';
    if (GUESTS.length >= 8) GUESTS.splice(4, 1);
    GUESTS.push([v, 'guest']); drawGuests(GUESTS.length - 1); input.value = '';
  });

  /* Secret Santa: the reel */
  const sa = $('[data-card="santa"]');
  const track = $('.reel-track', sa);
  const spinNames = ['Jordan', 'Priya', 'Marcus', 'Ava', 'Sam', 'Jordan', 'Priya', 'Marcus', 'Ava', 'Sam', 'Jordan', 'Priya', 'Marcus', 'Ava'];
  const mark = '<svg class="mark" aria-hidden="true"><use href="#mark"></use></svg>';
  track.innerHTML = `<div class="reel-item">${mark}<span class="caption">Names not drawn yet</span></div>`
    + spinNames.map((n) => `<div class="reel-item"><span class="big">${esc(n)}</span></div>`).join('')
    + `<div class="reel-item" data-final><button type="button" class="reel-tap" data-reveal>${mark}<span class="caption">Your match · Tap to reveal</span></button></div>`;
  const ITEM = 136; const last = spinNames.length + 1;
  const finalItem = $('[data-final]', sa);
  const showFinal = (open) => {
    finalItem.innerHTML = open
      ? `<span class="caption">You got</span><span class="big">Sam</span><span class="caption">Shh. Keep it secret.</span>`
      : `<button type="button" class="reel-tap" data-reveal>${mark}<span class="caption">Your match · Tap to reveal</span></button>`;
    $('[data-hide]', sa).hidden = !open;
    $('[data-santa-line]', sa).textContent = open ? 'Only you can see this.' : '6 in · names are drawn';
  };
  $('[data-draw]', sa).addEventListener('click', async (e) => {
    const btn = e.currentTarget; btn.disabled = true; btn.textContent = 'Drawing names';
    const to = `translateY(${-last * ITEM}px)`;
    if (calm) track.style.transform = to;
    else await track.animate([{ transform: 'translateY(0)' }, { transform: to }], { duration: 1900, easing: 'cubic-bezier(.2,.8,.2,1)', fill: 'forwards' }).finished;
    track.style.transform = to; btn.hidden = true; showFinal(false);
  });
  sa.addEventListener('click', (e) => {
    if (e.target.closest('[data-reveal]')) showFinal(true);
    if (e.target.closest('[data-hide]')) showFinal(false);
  });

  /* Finale: the event chat */
  const elog = $('.echat-log');
  [['Jordan', 'Leaving at 4. Who’s in my car?'], ['Sam', 'Me. I’ve got the ice this time'], ['Ava', 'Bringing the speaker']].forEach(([w, t]) => { const b = bubble(w, t); b.classList.remove('pop-in'); elog.append(b); });
  const REPLIES = [['Priya', 'Ha. See you Saturday'], ['Marcus', 'Saving you a spot in the hot tub'], ['Jordan', 'Noted. 4 PM sharp']];
  let ri = 0;
  $('[data-echat]').addEventListener('submit', async (e) => {
    e.preventDefault(); const input = $('#e-in'); const v = input.value.trim(); if (!v) return;
    elog.append(bubble('me', v.slice(0, 80))); input.value = '';
    while (elog.children.length > 6) elog.firstElementChild.remove();
    const ty = typing(); await wait(500); elog.append(ty); await wait(900); ty.remove();
    const [w, t] = REPLIES[ri++ % REPLIES.length]; elog.append(bubble(w, t));
    while (elog.children.length > 6) elog.firstElementChild.remove();
  });

  const top = $('.top');
  const onTop = () => top.classList.toggle('is-scrolled', scrollY > 8);
  addEventListener('scroll', onTop, { passive: true }); onTop();

  const closing = $('.closing');
  const cl = new IntersectionObserver(([en]) => { if (en.isIntersecting) { closing.classList.add('is-in'); cl.disconnect(); } }, { threshold: 0.4 });
  cl.observe(closing);
}
