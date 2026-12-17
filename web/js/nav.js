/* roundsapp.net: the top bar's links on the pages that make and show events (Sprint 18 Part B),
   and on the home page. "Your events" shows once someone is signed in on this browser;
   "Create an event" hides on the page that creates one. Reads the session only: no request. */
window.Rounds = window.Rounds || {};
(function (R) {
  'use strict';

  var SESSION_KEY = 'rounds.web.session';

  function signedIn() {
    if (R.auth) { return R.auth.signedIn(); }
    try { return Boolean(window.localStorage.getItem(SESSION_KEY)); } catch (e) { return false; }
  }

  function refreshNav() {
    var mine = document.getElementById('nav-your-events');
    var create = document.getElementById('nav-create');
    if (mine) { mine.hidden = !signedIn(); }
    if (create) { create.hidden = window.location.pathname.replace(/\/$/, '') === '/create'; }
  }

  R.site = { refreshNav: refreshNav };
  refreshNav();
})(window.Rounds);
