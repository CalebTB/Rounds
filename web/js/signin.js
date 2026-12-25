/* roundsapp.net: the sign-in step (Sprint 18 Part B, Builds line 3). The host signs in at
   "Create and share the link", or on Your events. No board draws it: it uses the page's own
   card, fields and buttons (part note, B3). Two steps: the email, then the 6-digit code from
   the app's own sign-in email. Sign in with Apple sits above the email once it is set up. */
(function (R) {
  'use strict';

  var h = R.h;
  var EMAIL_SHAPE = /^[^\s@]+@[^\s@]+\.[^\s@]+$/;

  var WORDS = {
    emailLabel: 'Your email',
    send: 'Send me a code',
    sending: 'Sending',
    apple: 'Continue with Apple',
    or: 'or',
    sentTo: function (email) { return 'We sent a 6-digit code to ' + email + '. It works for 10 minutes.'; },
    codeLabel: 'Code',
    check: 'Sign in',
    checking: 'Signing in',
    resend: 'Send a new code',
    resendIn: function (s) { return 'Send a new code in ' + s + 's'; },
    otherEmail: 'Use another email',
    badEmail: 'Check the email address.',
    badCode: 'Enter the 6 digits from the email.',
    wrongCode: 'That code didn’t work. Check it, or send a new one.',
    tooMany: 'Too many tries for now. Wait a few minutes, then try again.',
    turnstile: 'Couldn’t check this browser. Try again.',
    offline: 'Couldn’t reach Rounds. Check your connection and try again.',
    appleFailed: 'Signing in with Apple didn’t finish. Try again, or use your email.',
    small: 'Rounds uses the same account in the app. New here? This makes your account.'
  };

  function sendProblem(error) {
    if (error && error.message === 'turnstile') { return WORDS.turnstile; }
    if (error.status === 0) { return WORDS.offline; }
    if (error.status === 429) { return WORDS.tooMany; }
    if (/captcha/i.test(error.code + ' ' + JSON.stringify(error.body || ''))) { return WORDS.turnstile; }
    if (error.code === 'email_address_invalid' || error.code === 'validation_failed') { return WORDS.badEmail; }
    return WORDS.offline;
  }

  function checkProblem(error) {
    if (error.status === 0) { return WORDS.offline; }
    if (error.status === 429) { return WORDS.tooMany; }
    return WORDS.wrongCode;
  }

  // panel({ title, lede, failed, onSignedIn }): the card, ready to place on a page.
  function panel(options) {
    var root = h('section', { class: 'card answer signin', 'aria-labelledby': 'signin-title' });
    var email = '';
    var resendTimer = null;

    function field(id, label, input) {
      return h('label', { class: 'field', for: id }, h('span', null, label), input);
    }

    function errorLine(id) { return h('p', { class: 'footnote error', id: id, role: 'alert', hidden: true }); }

    function showError(line, input, text) {
      line.textContent = text || '';
      line.hidden = !text;
      if (input) {
        input.setAttribute('aria-invalid', text ? 'true' : 'false');
        if (text) { R.motion.replay(input.closest('.field'), 'is-bad'); }
      }
    }

    function head() {
      return [
        h('h2', { class: 'title-2', id: 'signin-title', tabindex: '-1' }, options.title),
        options.lede ? h('p', { class: 'callout muted' }, options.lede) : null
      ];
    }

    function stepEmail(message) {
      window.clearInterval(resendTimer);
      var input = h('input', { id: 'signin-email', type: 'email', autocomplete: 'email', inputmode: 'email', maxlength: '254', 'aria-describedby': 'signin-email-error' });
      input.value = email;
      var error = errorLine('signin-email-error');
      var button = h('button', { type: 'submit', class: 'btn btn-lg btn-block' }, WORDS.send);
      var form = h('form', { class: 'stack gap-3', novalidate: true },
        field('signin-email', WORDS.emailLabel, input), error, button);

      form.addEventListener('submit', function (event) {
        event.preventDefault();
        var typed = input.value.trim().toLowerCase();
        if (!EMAIL_SHAPE.test(typed)) { showError(error, input, WORDS.badEmail); input.focus(); return; }
        showError(error, input, '');
        button.disabled = true;
        button.textContent = WORDS.sending;
        R.turnstile.token().then(function (captcha) { return R.auth.sendCode(typed, captcha); }).then(function () {
          email = typed;
          stepCode();
        }, function (problem) {
          button.disabled = false;
          button.textContent = WORDS.send;
          showError(error, input, sendProblem(problem));
        });
      });

      var apple = R.config.appleSignIn ? [
        h('a', { class: 'btn btn-lg btn-block btn-apple', href: R.auth.appleUrl(), onclick: R.auth.startApple }, WORDS.apple),
        h('p', { class: 'footnote muted or-line' }, WORDS.or)
      ] : null;

      R.clear(root);
      root.appendChild(h('div', { class: 'stack gap-2' }, head()));
      if (apple) { root.appendChild(h('div', { class: 'stack gap-2' }, apple)); }
      root.appendChild(form);
      root.appendChild(h('p', { class: 'footnote muted' }, WORDS.small));
      if (message) { showError(error, null, message); }
      R.turnstile.start();
      return input;
    }

    function stepCode() {
      var input = h('input', {
        id: 'signin-code', type: 'text', inputmode: 'numeric', autocomplete: 'one-time-code',
        maxlength: String(R.config.codeLength), pattern: '[0-9]*', 'aria-describedby': 'signin-code-error'
      });
      var error = errorLine('signin-code-error');
      var button = h('button', { type: 'submit', class: 'btn btn-lg btn-block' }, WORDS.check);
      var resend = h('button', { type: 'button', class: 'linklike', disabled: true }, WORDS.resendIn(60));
      var other = h('button', { type: 'button', class: 'linklike', onclick: function () { stepEmail().focus(); } }, WORDS.otherEmail);
      var form = h('form', { class: 'stack gap-3', novalidate: true },
        h('p', { class: 'callout' }, WORDS.sentTo(email)),
        field('signin-code', WORDS.codeLabel, input), error, button,
        h('div', { class: 'signin-links' }, resend, other));

      var waitUntil = Date.now() + R.config.resendAfterMs;
      function tick() {
        var left = Math.ceil((waitUntil - Date.now()) / 1000);
        resend.disabled = left > 0;
        resend.textContent = left > 0 ? WORDS.resendIn(left) : WORDS.resend;
        if (left <= 0) { window.clearInterval(resendTimer); }
      }
      window.clearInterval(resendTimer);
      resendTimer = window.setInterval(tick, 1000);
      tick();

      resend.addEventListener('click', function () {
        resend.disabled = true;
        R.turnstile.token().then(function (captcha) { return R.auth.sendCode(email, captcha); }).then(function () {
          waitUntil = Date.now() + R.config.resendAfterMs;
          resendTimer = window.setInterval(tick, 1000);
          tick();
          R.toast('New code sent');
          input.focus();
        }, function (problem) { resend.disabled = false; showError(error, null, sendProblem(problem)); });
      });

      form.addEventListener('submit', function (event) {
        event.preventDefault();
        var typed = input.value.replace(/\D/g, '');
        if (typed.length !== R.config.codeLength) { showError(error, input, WORDS.badCode); input.focus(); return; }
        showError(error, input, '');
        button.disabled = true;
        button.textContent = WORDS.checking;
        R.auth.verifyCode(email, typed).then(function () {
          window.clearInterval(resendTimer);
          options.onSignedIn();
        }, function (problem) {
          button.disabled = false;
          button.textContent = WORDS.check;
          showError(error, input, checkProblem(problem));
          input.select();
        });
      });

      R.clear(root);
      root.appendChild(h('div', { class: 'stack gap-2' }, head()));
      root.appendChild(form);
      input.focus();
    }

    stepEmail(options.failed ? WORDS.appleFailed : '');
    return root;
  }

  R.signin = { panel: panel };
})(window.Rounds);
