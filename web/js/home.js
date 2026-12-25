/* roundsapp.net: the home page's live demos (Sprint 17.6), from the Rounds Website preview's main.js.
   The sample phone's holiday party, the bring list's Claim, and Pay and Nudge act as they do in the app,
   and the One-offs band's sample invite (Sprint 18) shows a real date.
   Nothing is saved. How things move is in motion.css and motion.js. */
(function (R) {
  'use strict';

  var $ = R.$;

  // Home page demo: answer the holiday party from the event row, as in the app.
  function demoRsvp() {
    var looks = { going: ['Going', 'chip-going'], maybe: ['Maybe', 'chip-maybe'], cant: ['Can’t go', ''] };
    var buttons = $('demo-rsvp');
    var reply = $('demo-reply');
    var status = $('demo-status');
    var tile = $('demo-tile');

    function set(answer) {
      var look = looks[answer];
      status.hidden = !look;
      reply.hidden = Boolean(look);
      buttons.hidden = Boolean(look);
      tile.classList.toggle('date-tile-reply', !look);
      if (look) {
        status.textContent = look[0];
        status.className = 'chip chip-sm ' + look[1];
        R.motion.replay(status, 'pop-in');
      } else {
        R.motion.replay(buttons, 'settle-in');
      }
    }
    buttons.addEventListener('click', function (event) {
      var button = event.target.closest('[data-rsvp]');
      if (button) { set(button.getAttribute('data-rsvp')); status.focus(); }
    });
    status.addEventListener('click', function () { set(null); });
  }

  // Home page demo: claim something on the bring list.
  function demoClaim() {
    var button = $('demo-claim');
    button.addEventListener('click', function () {
      var on = button.getAttribute('aria-pressed') !== 'true';
      button.setAttribute('aria-pressed', String(on));
      button.textContent = on ? 'You’re bringing it' : 'Claim';
      button.classList.toggle('btn-done', on);
      button.classList.toggle('btn-quiet', !on);
      R.motion.replay(button, 'bump');
    });
  }

  // Home page demo: pay a friend back, and nudge the one who owes you.
  function demoMoney() {
    var pay = $('demo-pay');
    var nudge = $('demo-nudge');
    pay.addEventListener('click', function () {
      var paid = pay.getAttribute('aria-pressed') !== 'true';
      pay.setAttribute('aria-pressed', String(paid));
      pay.textContent = paid ? 'Paid' : 'Pay';
      pay.classList.toggle('btn-done', paid);
      pay.classList.toggle('btn-coral', !paid);
      R.motion.replay(pay, 'bump');
    });
    nudge.addEventListener('click', function () {
      var sent = nudge.getAttribute('aria-pressed') !== 'true';
      nudge.setAttribute('aria-pressed', String(sent));
      nudge.textContent = sent ? 'Nudged' : 'Nudge';
      R.motion.replay(nudge, 'wiggle');
    });
  }

  // The One-offs band's sample invite: a Saturday about a week out, at 7 PM.
  function sampleCard() {
    var when = new Date();
    when.setDate(when.getDate() + 6);
    while (when.getDay() !== 6) { when.setDate(when.getDate() + 1); }
    var month = $('band-month');
    if (!month) { return; }
    month.textContent = when.toLocaleDateString('en-US', { month: 'short' });
    $('band-day').textContent = String(when.getDate());
    $('band-when').textContent = when.toLocaleDateString('en-US', { weekday: 'long', month: 'short', day: 'numeric' }) + ' · 7 PM';
  }

  demoRsvp();
  demoClaim();
  demoMoney();
  sampleCard();
  R.motion.init();
})(window.Rounds);
