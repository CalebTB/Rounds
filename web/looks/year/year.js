{
  const calm = matchMedia('(prefers-reduced-motion: reduce)').matches;
  const $ = (s, el = document) => el.querySelector(s);
  const $$ = (s, el = document) => [...el.querySelectorAll(s)];
  const root = document.documentElement;
  const wait = (ms) => new Promise((r) => setTimeout(r, calm ? 0 : ms));
  const esc = (s) => String(s).replace(/[&<>"']/g, (c) => ({ '&': '&amp;', '<': '&lt;', '>': '&gt;', '"': '&quot;', "'": '&#39;' }[c]));
  const MONTHS = ['January', 'February', 'March', 'April', 'May', 'June', 'July', 'August', 'September', 'October', 'November', 'December'];
  const TONE = { coral: 'var(--coral)', sunny: 'var(--sunny)', mint: 'var(--mint)', plum: 'var(--plum)' };
  const CREW = { You: 'av-coral', Jordan: 'av-plum', Priya: 'av-sunny', Sam: 'av-mint', Marcus: 'av-lav', Ava: 'av-plum' };
  const av = (name, cls = '') => `<span class="avatar ${CREW[name] || 'av-lav'} ${cls}" aria-hidden="true">${esc(name[0])}</span>`;

  /* ---------- The dial ---------- */
  const moments = $$('.moment');
  const svgNS = 'http://www.w3.org/2000/svg';
  const at = (frac, r) => { const a = frac * Math.PI * 2 - Math.PI / 2; return [200 + r * Math.cos(a), 200 + r * Math.sin(a)]; };
  $('.d-months').innerHTML = MONTHS.map((m, i) => {
    const [x, y] = at((i + 0.5) / 12, 128);
    const [x1, y1] = at(i / 12, 146); const [x2, y2] = at(i / 12, 156);
    return `<line x1="${x1}" y1="${y1}" x2="${x2}" y2="${y2}"></line><text x="${x}" y="${y}" data-m="${i}">${m.slice(0, 3)}</text>`;
  }).join('');
  $('.d-dots').innerHTML = moments.filter((m) => m.dataset.tone).map((m) => {
    const [x, y] = at((+m.dataset.month + 0.5) / 12, 168);
    return `<g class="d-dot" data-m="${m.dataset.month}" style="--dot:${TONE[m.dataset.tone]}"><circle cx="${x}" cy="${y}" r="9"></circle></g>`;
  }).join('');

  const face = $('.dial-face');
  const faceMonth = $('[data-dial-month]');
  const faceWhat = $('[data-dial-what]');
  const nowMonth = $('[data-now-month]');
  let current = -2;
  const setNow = (idx) => {
    if (idx === current) return;
    current = idx;
    const m = moments[idx];
    const month = m ? +m.dataset.month : -1;
    const label = !m ? 'The year' : month > 11 ? 'Next year' : MONTHS[month];
    const what = !m ? 'One crew, twelve months' : m.dataset.what;
    face.classList.add('is-swapping');
    setTimeout(() => { faceMonth.textContent = label; faceWhat.textContent = what; nowMonth.textContent = label; face.classList.remove('is-swapping'); }, calm ? 0 : 160);
    $$('.d-months text').forEach((t) => t.classList.toggle('is-now', +t.dataset.m === month));
    $$('.d-dot').forEach((d) => { const dm = +d.dataset.m; d.classList.toggle('is-now', dm === month); d.classList.toggle('is-past', dm < month); });
  };

  // Each moment pins a point on the year (its month's middle). Between two moments the hand glides.
  let anchors = [];
  const measure = () => {
    const vh = innerHeight;
    const yearTop = $('#year').getBoundingClientRect().top + scrollY;
    anchors = [{ y: yearTop - vh * 0.75, v: 0, idx: -1 }].concat(moments.map((m, i) => {
      const r = m.getBoundingClientRect();
      const month = +m.dataset.month;
      return { y: r.top + scrollY + r.height / 2 - vh / 2, v: month > 11 ? 1 : (month + 0.5) / 12, idx: i };
    }));
  };
  let ticking = false;
  const onScroll = () => {
    ticking = false;
    const y = scrollY;
    let v = 0; let idx = -1;
    for (let i = 0; i < anchors.length; i++) {
      const a = anchors[i]; const b = anchors[i + 1];
      if (y >= a.y) { v = a.v; idx = a.idx; }
      if (b && y >= a.y && y < b.y) { v = a.v + (b.v - a.v) * ((y - a.y) / (b.y - a.y)); idx = (y - a.y) / (b.y - a.y) > 0.5 ? b.idx : a.idx; break; }
    }
    root.style.setProperty('--year', Math.max(0, Math.min(1, v)).toFixed(4));
    setNow(idx);
  };
  addEventListener('scroll', () => { if (!ticking) { ticking = true; requestAnimationFrame(onScroll); } }, { passive: true });
  addEventListener('resize', () => { measure(); onScroll(); });
  addEventListener('load', () => { measure(); onScroll(); });
  measure(); onScroll();

  // On a phone the big dial scrolls away; a small one then rides in the top bar.
  const dialWatch = new IntersectionObserver(([e]) => document.body.classList.toggle('dial-gone', !e.isIntersecting && e.boundingClientRect.top < 0));
  dialWatch.observe($('.dial-svg'));

  // Each moment settles in once, and its demo starts playing the first time it is seen.
  const starters = {};
  moments.forEach((m) => { m.classList.add('is-waiting'); [...m.children].forEach((c, i) => c.style.setProperty('--i', i)); });
  const seen = new IntersectionObserver((entries) => entries.forEach((e) => {
    if (!e.isIntersecting) return;
    e.target.classList.remove('is-waiting');
    seen.unobserve(e.target);
    const demo = $('[data-demo]', e.target);
    if (demo && starters[demo.dataset.demo]) setTimeout(starters[demo.dataset.demo], calm ? 0 : 500);
  }), { rootMargin: '0px 0px -25% 0px' });
  moments.forEach((m) => seen.observe(m));

  /* ---------- January: find a date ---------- */
  const poll = $('[data-demo="poll"]');
  const DAYS = [{ dow: 'Sat', day: 9, who: ['Jordan', 'Sam'] }, { dow: 'Sat', day: 16, who: ['Priya', 'Marcus', 'Ava', 'Jordan'] }, { dow: 'Sat', day: 23, who: ['Ava', 'Sam'] }];
  const shown = DAYS.map(() => []);
  const mine = new Set();
  const drawPoll = () => {
    const counts = DAYS.map((d, i) => shown[i].length + (mine.has(i) ? 1 : 0));
    const best = Math.max(...counts);
    $('.poll-days', poll).innerHTML = DAYS.map((d, i) => {
      const who = shown[i].concat(mine.has(i) ? ['You'] : []);
      return `<button type="button" class="pday${mine.has(i) ? ' is-mine' : ''}${counts[i] === best && best > 0 ? ' is-best' : ''}" data-day="${i}" aria-pressed="${mine.has(i)}" style="--share:${counts[i] / 6}">
        <span class="date-tile"><span>Jan</span><b>${d.day}</b></span>
        <span class="pday-who"><span class="avatar-stack">${who.map((n) => av(n, 'avatar-xs')).join('')}</span><span class="pday-count">${counts[i]} can make it</span></span>
        <span class="tick"><svg class="icon"><use href="#i-check"></use></svg></span></button>`;
    }).join('');
    $('[data-poll-note]', poll).textContent = mine.size ? `You can do ${mine.size} of 3 days` : 'You haven’t voted yet';
    $('[data-poll-pick]', poll).disabled = !mine.size;
  };
  poll.addEventListener('click', (e) => {
    const day = e.target.closest('.pday');
    if (day) { const i = +day.dataset.day; mine.has(i) ? mine.delete(i) : mine.add(i); drawPoll(); $(`[data-day="${i}"] .tick`, poll).classList.add('pop-in'); return; }
    if (e.target.closest('[data-poll-pick]')) {
      const counts = DAYS.map((d, i) => shown[i].length + (mine.has(i) ? 1 : 0));
      const pick = counts.indexOf(Math.max(...counts));
      $('[data-ev-dow]', poll).textContent = DAYS[pick].dow;
      $('[data-ev-day]', poll).textContent = DAYS[pick].day;
      poll.classList.add('is-picked');
      const ev = $('.poll-event', poll); ev.hidden = false; ev.classList.remove('settle-in'); void ev.offsetWidth; ev.classList.add('settle-in');
      return;
    }
    const r = e.target.closest('[data-rsvp]');
    if (r) { $$('[data-rsvp]', poll).forEach((b) => b.setAttribute('aria-pressed', String(b === r))); r.classList.remove('pop-in'); void r.offsetWidth; r.classList.add('pop-in'); return; }
    if (e.target.closest('[data-poll-reset]')) { poll.classList.remove('is-picked'); $('.poll-event', poll).hidden = true; $$('[data-rsvp]', poll).forEach((b) => b.removeAttribute('aria-pressed')); drawPoll(); }
  });
  drawPoll();
  starters.poll = async () => {
    // The answers come in one at a time, the way they would from the group.
    const order = [[1, 'Priya'], [0, 'Jordan'], [1, 'Marcus'], [2, 'Ava'], [1, 'Ava'], [0, 'Sam'], [1, 'Jordan'], [2, 'Sam']];
    for (const [i, n] of order) { shown[i].push(n); drawPoll(); await wait(420); }
  };

  /* ---------- March: birthdays ---------- */
  const bday = $('[data-demo="bday"]');
  const TODAY = new Date(2027, 2, 6);
  const BDAYS = [['Priya', 2, 13], ['Sam', 4, 2], ['Jordan', 6, 9], ['Ava', 8, 21], ['Marcus', 10, 30], ['You', 0, 28]]
    .map(([n, m, d]) => { let at = new Date(2027, m, d); if (at < TODAY) at = new Date(2028, m, d); return { n, m, d, days: Math.round((at - TODAY) / 864e5) }; })
    .sort((a, b) => a.days - b.days);
  $('.bday-tiles', bday).innerHTML = BDAYS.map((b, i) => `<button type="button" role="listitem" class="btile${i === 0 ? ' is-next' : ''}" data-b="${i}" aria-pressed="false">${av(b.n)}<span class="caption-strong">${esc(b.n)}</span><span class="caption">${MONTHS[b.m].slice(0, 3)} ${b.d}</span></button>`).join('');
  bday.addEventListener('click', (e) => {
    const t = e.target.closest('.btile'); if (!t) return;
    const b = BDAYS[+t.dataset.b];
    $$('.btile', bday).forEach((x) => x.setAttribute('aria-pressed', String(x === t)));
    const whose = b.n === 'You' ? 'Your birthday' : `${b.n}’s birthday`;
    $('[data-bday-line]', bday).textContent = `${whose}, ${MONTHS[b.m]} ${b.d}, in ${b.days} days. The group hears a week before.`;
  });
  starters.bday = () => bday.classList.add('is-on');

  /* ---------- April: a circle ---------- */
  const circle = $('[data-demo="circle"]');
  const PEOPLE = ['You', 'Jordan', 'Priya', 'Sam', 'Marcus', 'Ava'];
  const picked = new Set(['You']);
  $('.circle-people', circle).innerHTML = PEOPLE.map((n) => `<button type="button" class="cperson" data-p="${n}" aria-pressed="${n === 'You'}"${n === 'You' ? ' disabled' : ''}>${av(n)}<span>${esc(n)}</span></button>`).join('');
  const list = (a) => (a.length < 2 ? a.join('') : `${a.slice(0, -1).join(', ')} and ${a[a.length - 1]}`);
  const drawCircle = () => {
    const left = 4 - picked.size;
    circle.classList.toggle('is-full', left === 0);
    $('[data-circle-count]', circle).textContent = left ? `Tap ${['', 'one more', 'two more', 'three'][left]} ${left === 3 ? 'friends' : ''}`.trim() : 'Four tickets';
    const out = PEOPLE.filter((n) => !picked.has(n));
    $('[data-circle-line]', circle).textContent = left === 0 ? `Only ${list([...picked])} see the concert. ${list(out)} never see it.` : picked.size > 1 ? `So far: ${list([...picked])}.` : 'The whole group sees it.';
  };
  circle.addEventListener('click', (e) => {
    const b = e.target.closest('.cperson'); if (!b || b.disabled) return;
    const n = b.dataset.p;
    if (picked.has(n)) picked.delete(n); else if (picked.size < 4) picked.add(n); else return;
    b.setAttribute('aria-pressed', String(picked.has(n)));
    $$('.cperson', circle).forEach((x) => x.setAttribute('aria-pressed', String(picked.has(x.dataset.p))));
    drawCircle();
  });
  drawCircle();

  /* ---------- June: guests ---------- */
  const guests = $('[data-demo="guests"]');
  // A sample QR: the three corner squares and a fixed scatter of dots. It doesn't scan to anything.
  const qr = []; let seed = 7;
  const rnd = () => (seed = (seed * 16807) % 2147483647) / 2147483647;
  const finder = (x, y) => { qr.push([x, y, 7, 7], [x + 1, y + 1, 5, 5, 'w'], [x + 2, y + 2, 3, 3]); };
  for (let y = 0; y < 29; y++) for (let x = 0; x < 29; x++) {
    const inF = (x < 8 && y < 8) || (x > 20 && y < 8) || (x < 8 && y > 20);
    if (!inF && rnd() > 0.52) qr.push([x, y, 1, 1]);
  }
  finder(0, 0); finder(22, 0); finder(0, 22);
  $('.qr', guests).innerHTML = qr.map(([x, y, w, h, c]) => `<rect x="${x}" y="${y}" width="${w}" height="${h}"${c ? ' style="fill:#fff"' : ''}></rect>`).join('');
  const people = [['Jordan', 'host'], ['Priya'], ['Sam'], ['Lena', 'guest'], ['Theo', 'guest']];
  const drawGuests = (newest) => {
    $('.guest-list', guests).innerHTML = people.map(([n, tag], i) => `<span class="gchip${tag === 'guest' ? ' is-guest' : ''}${i === newest ? ' pop-in' : ''}">${av(n)}<span>${esc(n)}${tag ? ` · ${tag}` : ''}</span></span>`).join('');
  };
  drawGuests();
  $('[data-copy]', guests).addEventListener('click', async (e) => {
    const label = $('span', e.currentTarget);
    try { await navigator.clipboard.writeText('roundsapp.net/e/K7QM4RZP'); label.textContent = 'Copied'; } catch { label.textContent = 'Sample link'; }
    setTimeout(() => { label.textContent = 'Copy link'; }, 1800);
  });
  $('[data-guest-form]', guests).addEventListener('submit', (e) => {
    e.preventDefault();
    const input = $('#guest-name');
    const name = input.value.trim().slice(0, 24) || 'You';
    if (people.length >= 9) people.splice(5, 1);
    people.push([name, 'guest']);
    drawGuests(people.length - 1);
    input.value = '';
  });
  $('[data-make-round]', guests).addEventListener('click', (e) => {
    const on = guests.classList.toggle('is-round');
    e.currentTarget.textContent = on ? 'Undo' : 'It’s over. Make it a round';
    const list = $('.guest-list', guests);
    $('.round-made', list)?.remove();
    if (on) list.insertAdjacentHTML('beforeend', '<span class="round-made settle-in">Backyard crew is a group now</span>');
  });

  /* ---------- August: settle up ---------- */
  const money = $('[data-demo="money"]');
  let n = 6; let paid = '';
  const usd = (v) => `$${v % 1 ? v.toFixed(2) : v}`;
  const drawMoney = () => {
    const share = Math.round((840 / n) * 100) / 100;
    $('[data-people]', money).textContent = n;
    $('[data-share]', money).textContent = usd(share);
    $('.share-bar', money).innerHTML = Array.from({ length: n }, (_, i) => `<i class="${i === 0 ? (paid ? 'is-paid' : 'is-you') : ''}"></i>`).join('');
    $('[data-owe-line]', money).textContent = paid ? `Paid with ${paid} · you’re square` : `Your share of the cabin, split ${n} ways`;
    money.classList.toggle('is-paid', !!paid);
    $$('[data-step]', money).forEach((b) => { b.disabled = (b.dataset.step < 0 && n <= 2) || (b.dataset.step > 0 && n >= 10); });
  };
  money.addEventListener('click', (e) => {
    const s = e.target.closest('[data-step]');
    if (s) { n = Math.max(2, Math.min(10, n + +s.dataset.step)); drawMoney(); $('[data-share]', money).classList.remove('pop-in'); void money.offsetWidth; $('[data-share]', money).classList.add('pop-in'); return; }
    const p = e.target.closest('[data-pay]');
    if (p) { paid = paid === p.dataset.pay ? '' : p.dataset.pay; $$('[data-pay]', money).forEach((b) => b.setAttribute('aria-pressed', String(b.dataset.pay === paid))); drawMoney(); return; }
    const nd = e.target.closest('[data-nudge]');
    if (nd && !nd.disabled) { nd.textContent = 'Nudged'; nd.disabled = true; nd.classList.add('btn-done'); }
  });
  drawMoney();

  /* ---------- November: bring list and chat ---------- */
  const nov = $('[data-demo="nov"]');
  const ITEMS = [['Turkey', 'Jordan'], ['Stuffing', 'Priya'], ['Cranberry sauce', ''], ['Pumpkin pie', 'Ava'], ['Ice', '']];
  const drawBring = (pop) => {
    $('.bring-rows', nov).innerHTML = ITEMS.map(([item, who], i) => `<div class="row"><span class="body-strong">${esc(item)}</span>${who === 'You'
      ? `<span class="claimer${pop === i ? ' pop-in' : ''}">${av('You')}You <button type="button" class="link-btn" data-undo="${i}">Undo</button></span>`
      : who ? `<span class="claimer">${av(who)}${esc(who)}</span>` : `<button type="button" class="btn btn-sm btn-quiet" data-claim="${i}">Claim</button>`}</div>`).join('');
  };
  drawBring();
  const log = $('.chat-log', nov);
  const say = (who, text) => {
    const b = document.createElement('div');
    b.className = `bubble pop-in${who === 'You' ? ' mine' : ''}`;
    b.innerHTML = who === 'You' ? esc(text) : `<b>${esc(who)}</b>${esc(text)}`;
    log.append(b);
    while (log.children.length > 5) log.firstElementChild.remove();
  };
  nov.addEventListener('click', (e) => {
    const c = e.target.closest('[data-claim]');
    if (c) { const i = +c.dataset.claim; ITEMS[i][1] = 'You'; drawBring(i); say('You', `I’ve got the ${ITEMS[i][0].toLowerCase()}.`); return; }
    const u = e.target.closest('[data-undo]');
    if (u) { ITEMS[+u.dataset.undo][1] = ''; drawBring(); }
  });
  $('[data-chat-form]', nov).addEventListener('submit', async (e) => {
    e.preventDefault();
    const input = $('#chat-in'); const text = input.value.trim(); if (!text) return;
    say('You', text.slice(0, 80)); input.value = '';
    await wait(900); say('Jordan', 'Love it. See you at 5.');
  });
  starters.nov = async () => {
    say('Priya', 'Anyone doing green beans?'); await wait(1100);
    say('Sam', 'Not it. I can grab ice though'); await wait(1100);
    say('Jordan', 'Claim it on the list so we don’t get three bags');
  };

  /* ---------- December: Secret Santa ---------- */
  const santa = $('[data-demo="santa"]');
  const GIVERS = ['Jordan', 'Priya', 'You', 'Sam', 'Marcus', 'Ava'];
  const MINE = 2;
  $('.santa-cards', santa).innerHTML = GIVERS.map((n, i) => `<div class="scard${i === MINE ? ' is-mine' : ''}" style="--i:${i};--sx:${(i % 3 - 1) * -40}px;--sy:${i < 3 ? 24 : -24}px;--sr:${(i % 2 ? 6 : -6)}deg">
    <div class="scard-in"><div class="scard-face scard-back">${i === MINE ? '<button type="button" class="sr" data-reveal-mine>Tap to reveal your match</button>' : ''}<svg class="mark" aria-hidden="true"><use href="#mark"></use></svg><span class="caption-strong">${i === MINE ? 'Yours' : esc(n)}</span></div>
    <div class="scard-face scard-front">${av('Sam')}<span class="caption">You got</span><span class="body-strong">Sam</span><span class="caption">Shh. Keep it secret.</span></div></div></div>`).join('');
  const cards = $('.santa-cards', santa);
  const mineCard = $$('.scard', santa)[MINE];
  let drawn = false;
  const reveal = () => { if (!drawn) return; mineCard.classList.add('is-open'); $('[data-santa-line]', santa).textContent = 'Only you can see this.'; };
  mineCard.addEventListener('click', reveal);
  $('[data-reveal-mine]', santa).addEventListener('click', reveal);
  $('[data-draw]', santa).addEventListener('click', async (e) => {
    const btn = e.currentTarget; btn.disabled = true; btn.textContent = 'Drawing names';
    cards.classList.add('is-shuffling');
    await wait(1000);
    cards.classList.remove('is-shuffling');
    drawn = true; btn.hidden = true;
    $('[data-santa-reset]', santa).hidden = false;
    $('[data-santa-line]', santa).textContent = '6 in · names are drawn. Tap yours to reveal.';
    $('.caption-strong', mineCard).textContent = 'Tap to reveal';
    mineCard.classList.add('pop-in');
  });
  $('[data-santa-reset]', santa).addEventListener('click', (e) => {
    drawn = false; mineCard.classList.remove('is-open', 'pop-in'); e.currentTarget.hidden = true;
    const btn = $('[data-draw]', santa); btn.hidden = false; btn.disabled = false; btn.textContent = 'Draw names';
    $('.caption-strong', mineCard).textContent = 'Yours';
    $('[data-santa-line]', santa).textContent = '6 in · names not drawn yet';
  });
}
