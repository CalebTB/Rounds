// The website's create flow, end to end on the local stack (Sprint 18 Part B, Done when 1 and the
// host's half of 3). Makes an event on /create, signs in with the emailed code (Mailpit), lands
// on the host's page, sees two web answers arrive, opens Your events, edits the event and removes it,
// saving a screenshot of each step.
//
//   supabase start
//   node tool/serve_web.cjs &              # web/ as Pages serves it, on http://127.0.0.1:8000
//   SERVICE_ROLE_KEY=<the local stack's, from supabase status> node tool/create_flow_check.cjs [shots folder]
//
// Needs Playwright (require('playwright')). Turnstile's script and Cloudflare's siteverify can't
// be reached from a build container, so the widget is a stub and POST /functions/v1/host is
// answered by calling web_create_event with the local service key, as the host function does
// once Turnstile passes (its own tests cover that half: supabase/functions/host/handler_test.ts).
// The service key is the local stack's only; never a real project's.
const { chromium } = require('playwright');
const fs = require('fs');

const SITE = 'http://127.0.0.1:8000';
const API = 'http://127.0.0.1:54321';
const SRK = process.env.SERVICE_ROLE_KEY;
if (!SRK) { console.error('Set SERVICE_ROLE_KEY to the local stack\'s (supabase status).'); process.exit(2); }
const OUT = process.argv[2] || 'build/create-flow-shots';
fs.mkdirSync(OUT, { recursive: true });
const email = 'host' + Date.now() + '@example.com';

const STUB = `window.turnstile = {
  _n: 0,
  render: function (box, o) { var id = 'w' + (++this._n); this[id] = o; setTimeout(function () { o.callback('XXXX.DUMMY.TOKEN.XXXX'); }, 20); return id; },
  reset: function (id) { var o = this[id]; setTimeout(function () { o.callback('XXXX.DUMMY.TOKEN.XXXX'); }, 20); },
  remove: function () {}
};
if (window.roundsTurnstileReady) window.roundsTurnstileReady();`;

async function code() {
  for (let i = 0; i < 40; i++) {
    const list = await (await fetch('http://127.0.0.1:54324/api/v1/search?query=to:' + encodeURIComponent(email))).json();
    if (list.messages && list.messages.length) {
      const msg = await (await fetch('http://127.0.0.1:54324/api/v1/message/' + list.messages[0].ID)).json();
      const m = /\b(\d{6})\b/.exec(msg.Text || msg.HTML);
      if (m) return m[1];
    }
    await new Promise(r => setTimeout(r, 250));
  }
  throw new Error('no code email');
}

(async () => {
  const browser = await chromium.launch();
  const ctx = await browser.newContext({ viewport: { width: 1280, height: 900 } });
  const page = await ctx.newPage();
  const logs = [];
  page.on('console', m => logs.push(m.type() + ': ' + m.text()));
  page.on('response', r => { if (r.status() >= 400) logs.push('HTTP ' + r.status() + ' ' + r.request().method() + ' ' + r.url()); });
  page.on('pageerror', e => logs.push('pageerror: ' + e.message));
  await ctx.route('https://challenges.cloudflare.com/**', r => r.fulfill({ contentType: 'text/javascript', body: STUB }));
  let hostCalls = 0;
  await ctx.route(API + '/functions/v1/host', async (r) => {
    if (r.request().method() === 'OPTIONS') return r.fulfill({ status: 204, headers: { 'Access-Control-Allow-Origin': SITE, 'Access-Control-Allow-Headers': 'Content-Type, Authorization' } });
    hostCalls++;
    const body = JSON.parse(r.request().postData());
    const token = r.request().headers()['authorization'].replace('Bearer ', '');
    const sub = JSON.parse(Buffer.from(token.split('.')[1], 'base64url').toString()).sub;
    const res = await fetch(API + '/rest/v1/rpc/web_create_event', {
      method: 'POST',
      headers: { apikey: SRK, Authorization: 'Bearer ' + SRK, 'Content-Type': 'application/json' },
      body: JSON.stringify({
        host_id: sub, host_name: body.host.name, host_birth_month: null, host_birth_day: null, address: '127.0.0.1',
        event_title: body.event.title, event_starts_at: body.event.starts_at, event_time_zone: body.event.time_zone,
        event_place_name: body.event.place_name, event_address: body.event.address, event_note: body.event.note,
        bring_list_on: body.event.bring_list_on, new_event_id: body.event.id
      })
    });
    const text = await res.text();
    r.fulfill({ status: res.ok ? 200 : 422, contentType: 'application/json', headers: { 'Access-Control-Allow-Origin': SITE }, body: res.ok ? text : JSON.stringify({ error: 'invalid_event', detail: text }) });
  });

  // 1. The create page, filled in.
  await page.goto(SITE + '/create/');
  await page.fill('#ev-title', 'Dana’s 30th');
  await page.fill('#ev-place', 'The Alibi');
  await page.fill('#ev-address', '88 Canal Street');
  await page.fill('#ev-note', 'Dress warm.');
  await page.click('#ev-bring');
  for (const t of ['A bag of ice', 'Folding chairs']) { await page.fill('#ev-slot', t); await page.click('#ev-slot-add'); }
  await page.fill('#ev-host', 'Dana');
  await page.screenshot({ path: OUT + '/1-create.png', fullPage: true });

  // 2. Create: the sign-in step takes the button's place.
  await page.click('#create-submit');
  await page.waitForSelector('#signin-email');
  await page.fill('#signin-email', email);
  await page.screenshot({ path: OUT + '/2-signin.png', fullPage: true });
  await page.click('.signin button[type=submit]');
  await page.waitForSelector('#signin-code');
  await page.screenshot({ path: OUT + '/3-code.png', fullPage: true });
  await page.fill('#signin-code', await code());
  await page.click('.signin button[type=submit]');

  // 3. The host's page.
  await page.waitForURL(/\/events\/[A-Z0-9]{8}$/, { timeout: 15000 }).catch(() => {});
  const url = page.url();
  console.log('landed', url, 'host calls', hostCalls);
  return finish(browser, page, logs, url);
})().catch(e => { console.error('FAILED', e); process.exit(1); });

async function rpc(name, args) {
  const res = await fetch(API + '/rest/v1/rpc/' + name, {
    method: 'POST', headers: { apikey: SRK, Authorization: 'Bearer ' + SRK, 'Content-Type': 'application/json' }, body: JSON.stringify(args)
  });
  return res.text();
}

async function finish(browser, page, logs, url) {
  const code = url.split('/').pop();
  await page.waitForTimeout(1500);
  await page.screenshot({ path: OUT + '/4-host.png', fullPage: true });
  // Two guests answer on the web (as the guest function would), then the host comes back to the tab.
  console.log(await rpc('guest_answer', { code, guest_token: 'a'.repeat(64), name: 'Riley', answer: 'going', plus_ones: 1, address: '10.0.0.1' }));
  console.log(await rpc('guest_answer', { code, guest_token: 'b'.repeat(64), name: 'Kim', answer: 'maybe', plus_ones: 0, address: '10.0.0.2' }));
  await page.reload();
  await page.waitForSelector('.event-layout');
  await page.waitForTimeout(800);
  await page.screenshot({ path: OUT + '/5-host-answers.png', fullPage: true });
  // Your events.
  await page.click('a.back');
  await page.waitForSelector('.event-list');
  await page.screenshot({ path: OUT + '/6-your-events.png', fullPage: true });
  // Edit: a new name, one thing off the bring list and one on.
  await page.goto(SITE + '/create?edit=' + code);
  await page.waitForSelector('#create-form:not([hidden])');
  await page.waitForTimeout(500);
  await page.fill('#ev-title', 'Dana’s 30th, upstairs');
  await page.click('#ev-slots li:first-child button');
  await page.fill('#ev-slot', 'Candles'); await page.click('#ev-slot-add');
  await page.screenshot({ path: OUT + '/7-edit.png', fullPage: true });
  await page.click('#create-submit');
  await page.waitForURL(new RegExp('/events/' + code + '$'));
  await page.waitForSelector('.event-layout');
  await page.waitForTimeout(800);
  await page.screenshot({ path: OUT + '/8-after-edit.png', fullPage: true });
  // Phone width.
  await page.setViewportSize({ width: 390, height: 844 });
  await page.screenshot({ path: OUT + '/9-host-phone.png', fullPage: true });
  await page.goto(SITE + '/create');
  await page.waitForTimeout(600);
  await page.screenshot({ path: OUT + '/10-create-phone.png', fullPage: true });
  // Remove the event.
  await page.goto(SITE + '/events/' + code);
  await page.waitForSelector('.event-layout');
  await page.click('text=Remove event');
  await page.click('.confirm .btn-danger');
  await page.waitForURL(/\/events$/);
  await page.waitForTimeout(800);
  await page.screenshot({ path: OUT + '/11-removed.png', fullPage: true });
  console.log(logs.join('\n'));
  await browser.close();
}
