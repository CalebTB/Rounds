/* roundsapp.net: the /events page (Sprint 18 Part B). One page for Your events (/events) and the
   host's page for each event (/events/<CODE>): _redirects rewrites /events/* to it, so the address
   keeps the code. Signed out, it asks the host to sign in first. Confetti shows once, when the
   event was just made (Builds line 5). */
(function (R) {
  'use strict';

  var $ = R.$;
  var LOADING_AFTER_MS = 300;

  var WORDS = {
    signInTitle: 'Sign in to see your events',
    signInLede: 'Use the email or Apple account you made them with.'
  };

  function codeInPath() {
    var match = /^\/events\/([^/]+)\/?$/.exec(window.location.pathname);
    // /events/?code=<CODE> too, for web/ served without the rewrite (python3 -m http.server).
    var raw = match ? match[1] : new URLSearchParams(window.location.search).get('code');
    return raw ? decodeURIComponent(raw).toUpperCase() : null;
  }

  // A toast another page left for this one.
  function takeNote(key) {
    try {
      var value = window.sessionStorage.getItem(key);
      window.sessionStorage.removeItem(key);
      return value;
    } catch (e) { return null; }
  }

  function signIn(root, failed) {
    R.clear(root).appendChild(R.h('div', { class: 'signin-page' }, R.signin.panel({
      title: WORDS.signInTitle,
      lede: WORDS.signInLede,
      failed: failed,
      onSignedIn: function () { R.site.refreshNav(); route(root, false, true); }
    })));
    R.turnstile.start();
  }

  function celebrate() {
    R.motion.later(R.motion.ms('base'), function () {
      R.confetti.burst({ x: window.innerWidth / 2, y: window.innerHeight * 0.3, count: 110 });
    });
  }

  // focus: move to the page's heading, for keyboards and screen readers (not on the first load).
  function route(root, failed, focus) {
    if (!R.auth.signedIn()) { signIn(root, failed); return; }
    var code = codeInPath();
    var slow = window.setTimeout(function () { R.clear(root).appendChild(R.ui.loading()); }, LOADING_AFTER_MS);
    var done = function () { window.clearTimeout(slow); };
    var toast = takeNote('rounds.toast');
    var justMade = takeNote('rounds.justMade');

    var shown = code && R.config.codeShape.test(code)
      ? R.host.show(root, code, justMade === code).then(function (ev) { if (ev && justMade === code) { celebrate(); } })
      : R.host.list(root);
    shown.then(function () {
      done();
      if (toast) { R.toast(toast); }
      var heading = focus && root.querySelector('h1[tabindex]');
      if (heading) { heading.focus({ preventScroll: true }); }
    }, function () {
      done();
      R.auth.signOut();
      signIn(root, false);
    });
  }

  function init() {
    var root = $('events-root');
    R.auth.readReturn().then(function (back) {
      R.site.refreshNav();
      route(root, Boolean(back && back.failed));
    });
    // Coming back to the tab: the host sees answers that came in meanwhile.
    document.addEventListener('visibilitychange', function () {
      var code = codeInPath();
      if (document.visibilityState === 'visible' && code && R.auth.signedIn() && root.querySelector('.event-layout')) {
        R.host.reload(root, code).catch(function () { /* Kept as it was. */ });
      }
    });
  }

  R.events = { init: init };
})(window.Rounds);
