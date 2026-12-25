/* roundsapp.net: Cloudflare Turnstile for the create flow (Sprint 18 Part B, Builds line 6).
   Sending the sign-in code and making the event each spend one token. The widget is
   interaction-only: it shows, in the page's #turnstile-box, only when Cloudflare wants a tick.
   Each page has one box, in its HTML, so the widget never moves. */
(function (R) {
  'use strict';

  var SCRIPT = 'https://challenges.cloudflare.com/turnstile/v0/api.js?render=explicit&onload=roundsTurnstileReady';
  var state = { loading: false, id: null, box: null, token: null, waiting: [] };

  function deliver(token) {
    state.token = token;
    var waiting = state.waiting;
    state.waiting = [];
    waiting.forEach(function (w) { w(token); });
  }

  function render() {
    var box = document.getElementById('turnstile-box');
    if (!window.turnstile || !box) { return; }
    if (state.id !== null && state.box === box) { return; }
    if (state.id !== null) {
      try { window.turnstile.remove(state.id); } catch (e) { /* Already gone with its box. */ }
      state.token = null;
    }
    state.box = box;
    state.id = window.turnstile.render(box, {
      sitekey: R.config.turnstileSiteKey,
      appearance: 'interaction-only',
      size: 'flexible',
      callback: deliver,
      'expired-callback': function () { state.token = null; },
      'error-callback': function () { state.token = null; }
    });
  }

  window.roundsTurnstileReady = render;

  function start() {
    if (window.turnstile) { render(); return; }
    if (state.loading) { return; }
    state.loading = true;
    var script = document.createElement('script');
    script.src = SCRIPT;
    script.async = true;
    script.onerror = function () { state.loading = false; };
    document.head.appendChild(script);
  }

  // A fresh token, used once. Rejects when none comes in time.
  function token() {
    var ready = state.token
      ? Promise.resolve(state.token)
      : new Promise(function (resolve, reject) {
        var timer = window.setTimeout(function () {
          state.waiting = state.waiting.filter(function (w) { return w !== done; });
          reject(new Error('turnstile'));
        }, R.config.turnstileWaitMs);
        function done(t) { window.clearTimeout(timer); resolve(t); }
        state.waiting.push(done);
        start();
      });
    return ready.then(function (t) {
      state.token = null;
      if (window.turnstile && state.id !== null) { window.turnstile.reset(state.id); }
      return t;
    });
  }

  R.turnstile = { start: start, token: token };
})(window.Rounds);
