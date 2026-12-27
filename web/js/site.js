/* roundsapp.net: what every page shares (Sprint 17.6): where to get the app,
   named once, and the top bar's line once the page scrolls. The home page's
   store buttons and the invite page (/join) read the store links.

   - APP_STORE_URL: Rounds' page on the App Store. Anything that isn't an
     https link hides the App Store button on every page.
   - PLAY_STORE_URL: Rounds' page on Google Play. Until PLAY_PUBLIC, only the
     invite page offers it, and only on an Android phone, for the closed
     test's testers.
   - PLAY_PUBLIC: set to true once Rounds reaches production on Google Play.
     Until then the Google Play badge, and Google's trademark line with it,
     stay hidden.

   Each badge is Apple's or Google's own file in /badges, unaltered. A badge
   whose file isn't there stays hidden too (web/README.md). */
(function () {
  'use strict';

  var APP_STORE_URL = 'https://apps.apple.com/app/id6843744265';
  var PLAY_STORE_URL = 'https://play.google.com/store/apps/details?id=com.calebbyers.rounds';
  var PLAY_PUBLIC = false;

  // What the page says where a store button isn't shown yet.
  var SOON = {
    both: 'The app is on its way to iPhone and Android.',
    ios: 'Coming soon to iPhone.',
    android: 'Coming soon to Android.'
  };

  var appStoreUrl = APP_STORE_URL.indexOf('https://') === 0 ? APP_STORE_URL : '';

  window.RoundsSite = {
    appStoreUrl: appStoreUrl,
    playStoreUrl: PLAY_STORE_URL,
    playPublic: PLAY_PUBLIC
  };

  function each(selector, run) {
    [].forEach.call(document.querySelectorAll(selector), run);
  }

  // Which stores this page can send people to right now.
  function showStores(live) {
    var shown = { ios: false, android: false };
    var settled = 0;
    var badges = document.querySelectorAll('[data-store]');

    function finish() {
      var soon = !shown.ios && !shown.android ? SOON.both : !shown.ios ? SOON.ios : !shown.android ? SOON.android : '';
      each('[data-store-soon]', function (line) {
        line.textContent = soon;
        line.hidden = !soon;
      });
      each('[data-store-badges]', function (group) {
        group.hidden = !group.querySelector('[data-store]:not([hidden])');
      });
      each('[data-store-trademark]', function (line) { line.hidden = !shown.android; });
    }

    if (!badges.length) { finish(); return; }
    [].forEach.call(badges, function (badge) {
      var store = badge.getAttribute('data-store');
      var url = live[store];
      var img = badge.querySelector('img');
      function done(ok) {
        badge.hidden = !ok;
        if (ok) { badge.href = url; shown[store] = true; }
        settled += 1;
        if (settled === badges.length) { finish(); }
      }
      if (!url || !img) { done(false); return; }
      if (img.complete && img.naturalWidth) { done(true); return; }
      img.addEventListener('load', function () { done(true); }, { once: true });
      img.addEventListener('error', function () { done(false); }, { once: true });
      img.src = img.getAttribute('data-src');
    });
  }

  // The top bar: a line appears under it once the page has scrolled.
  function watchTopBar() {
    var bar = document.querySelector('.site-top');
    if (!bar) { return; }
    var update = function () { bar.classList.toggle('is-scrolled', window.scrollY > 4); };
    window.addEventListener('scroll', update, { passive: true });
    update();
  }

  function start() {
    watchTopBar();
    showStores({
      ios: appStoreUrl,
      android: PLAY_PUBLIC ? PLAY_STORE_URL : ''
    });
  }

  if (document.readyState === 'loading') {
    document.addEventListener('DOMContentLoaded', start);
  } else {
    start();
  }
})();
