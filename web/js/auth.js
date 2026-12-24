/* roundsapp.net: the host's sign-in (Sprint 18 Part B, Builds line 3). The same Supabase Auth
   account as the app's, so an event made here is in the selector when the host opens the app.

   - Email: Auth sends the app's own email, with a 6-digit code; the host types it here.
   - Apple: Auth's own Apple page, back to the page that asked (only once config.appleSignIn is on).

   The session is kept in the browser's storage, like the guest page's token (the plan's Decided,
   Dec 10), and refreshed before it runs out. Nothing here logs a token or an email. */
(function (R) {
  'use strict';

  var KEY = 'rounds.web.session';
  var EARLY_S = 60;   // refresh a token this many seconds before it runs out
  var STARTED = 'rounds.web.appleStarted';
  var RETURN_MS = 10 * 60 * 1000;   // how long a start of Sign in with Apple waits for its return
  var refreshing = null;

  function now() { return Math.floor(Date.now() / 1000); }

  function read() {
    try {
      var s = JSON.parse(window.localStorage.getItem(KEY));
      return s && s.access_token && s.refresh_token ? s : null;
    } catch (e) { return null; }
  }

  function write(session) {
    try {
      if (session) { window.localStorage.setItem(KEY, JSON.stringify(session)); }
      else { window.localStorage.removeItem(KEY); }
    } catch (e) { /* Storage is blocked: signed in for this page only. */ }
    memory = session;
  }
  var memory = read();

  function current() { return memory || read(); }

  // Auth's answer to a sign-in, as kept here.
  function keep(answer) {
    var session = {
      access_token: answer.access_token,
      refresh_token: answer.refresh_token,
      expires_at: Number(answer.expires_at) || now() + Number(answer.expires_in || 3600),
      user: answer.user ? { id: answer.user.id, email: answer.user.email || '' } : null
    };
    write(session);
    return session;
  }

  function refresh(session) {
    if (!refreshing) {
      refreshing = R.api.request('POST', '/auth/v1/token?grant_type=refresh_token', { body: { refresh_token: session.refresh_token } })
        .then(function (answer) { refreshing = null; return keep(answer); }, function (error) {
          refreshing = null;
          // Auth turned the refresh down: the host signs in again. Anything else: try later.
          if (error.status >= 400 && error.status < 500) { write(null); return null; }
          throw error;
        });
    }
    return refreshing;
  }

  // A good access token, or null when nobody is signed in.
  function token() {
    var session = current();
    if (!session) { return Promise.resolve(null); }
    if (session.expires_at - EARLY_S > now()) { return Promise.resolve(session.access_token); }
    return refresh(session).then(function (next) { return next ? next.access_token : null; });
  }

  // Sends the sign-in email. captcha is a Turnstile token: Auth checks it when CAPTCHA is on.
  function sendCode(email, captcha) {
    var body = { email: email, create_user: true };
    if (captcha) { body.gotrue_meta_security = { captcha_token: captcha }; }
    return R.api.request('POST', '/auth/v1/otp', { body: body });
  }

  function verifyCode(email, code) {
    return R.api.request('POST', '/auth/v1/verify', { body: { type: 'email', email: email, token: code } }).then(keep);
  }

  // Where Sign in with Apple starts. Auth sends the host back to this page, with the session after the #.
  function appleUrl() {
    var back = window.location.origin + window.location.pathname + window.location.search;
    return R.config.supabaseUrl + '/auth/v1/authorize?provider=apple&redirect_to=' + encodeURIComponent(back);
  }

  // Continue with Apple was tapped in this tab: the next return within RETURN_MS is ours.
  function startApple() {
    try { window.sessionStorage.setItem(STARTED, String(Date.now())); } catch (e) { /* Blocked: the return won't count. */ }
  }

  // Whether this tab started Sign in with Apple and its return is still due. Counts once.
  function returnIsDue() {
    if (!R.config.appleSignIn) { return false; }
    try {
      var started = Number(window.sessionStorage.getItem(STARTED));
      window.sessionStorage.removeItem(STARTED);
      return started > 0 && Date.now() - started < RETURN_MS;
    } catch (e) { return false; }
  }

  // Back from Apple: { signedIn: true }, { failed: true }, or null when this wasn't a return. A
  // session in the address that this tab didn't ask for is taken out of the address and not used,
  // so opening a link never signs anyone in or changes who is signed in.
  function readReturn() {
    var hash = window.location.hash.replace(/^#/, '');
    if (!/(^|&)(access_token|error)=/.test(hash)) { return Promise.resolve(null); }
    var params = new URLSearchParams(hash);
    window.history.replaceState(null, '', window.location.pathname + window.location.search);
    if (!returnIsDue()) { return Promise.resolve(null); }
    if (!params.get('access_token') || !params.get('refresh_token')) { return Promise.resolve({ failed: true }); }
    var session = keep({
      access_token: params.get('access_token'),
      refresh_token: params.get('refresh_token'),
      expires_at: params.get('expires_at'),
      expires_in: params.get('expires_in')
    });
    return R.api.request('GET', '/auth/v1/user', { token: session.access_token }).then(function (user) {
      session.user = { id: user.id, email: user.email || '' };
      write(session);
      return { signedIn: true };
    }, function () { return { signedIn: true }; });
  }

  function signOut() {
    var session = current();
    write(null);
    if (session) {
      R.api.request('POST', '/auth/v1/logout', { token: session.access_token }).catch(function () { /* Gone here already. */ });
    }
  }

  R.auth = {
    current: current,
    signedIn: function () { return Boolean(current()); },
    email: function () { var s = current(); return s && s.user ? s.user.email : ''; },
    token: token,
    sendCode: sendCode,
    verifyCode: verifyCode,
    appleUrl: appleUrl,
    startApple: startApple,
    readReturn: readReturn,
    signOut: signOut
  };
})(window.Rounds);
