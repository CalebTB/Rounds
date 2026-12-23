/* roundsapp.net: the create flow's settings, named once (Sprint 18 Part B).
   Which Supabase project the pages talk to follows the address they are served from:

   - roundsapp.net (Pages serves main): the live project. The create flow works there once
     Sprint 17's and 18's server pieces reach it with the v2 release.
   - Any other https address, such as Pages' preview of the dev branch
     (dev.<project>.pages.dev): staging, the staging-dev branch that follows dev.
   - Plain http (web/ served on this machine): the local stack, with Cloudflare's
     always-pass Turnstile test key, which pairs with the test secret in
     supabase/functions/.env.example.

   Every key here is a publishable one, meant to be public. A secret or service key never goes
   in a page. The limits match app_config, so the form accepts what the database accepts. */
window.Rounds = window.Rounds || {};
(function (R) {
  'use strict';

  var LIVE = {
    url: 'https://jyjgugcyfsbuqwtfzuqo.supabase.co',
    key: 'sb_publishable_KPstWzoY2OqGozL_VGugjQ_EIZhd9Pz',
    turnstileSiteKey: '0x4AAAAAAGiaWk68PMjWeT64'   // the widget's site key; public (web/README.md)
  };
  var STAGING = {
    url: 'https://mzmephyzwvhkipmqjeql.supabase.co',
    key: 'sb_publishable_XkWySLaaIAwNfanzxOQLWA_5lTyV8Pq',
    turnstileSiteKey: '0x4AAAAAAG-lO5o1RTXxE9Pw'   // "Rounds staging", staging's own widget; public
  };
  var LOCAL = {
    url: 'http://' + (window.location.hostname || '127.0.0.1') + ':54321',
    key: 'sb_publishable_ACJWlzQHlZjBrEguHvfOxg_3BJgxAaH',
    turnstileSiteKey: '1x00000000000000000000AA'
  };
  var LIVE_HOST = 'roundsapp.net';

  // Sign in with Apple on the web needs a Services ID and a return address set up first
  // (docs/sprints/sprint-18-part-b.md, "Sign in with Apple"). Until then the button stays hidden.
  var APPLE_SIGN_IN = false;

  var where = window.location.protocol !== 'https:' ? LOCAL
    : window.location.hostname === LIVE_HOST ? LIVE : STAGING;

  R.config = {
    supabaseUrl: where.url,
    supabaseKey: where.key,
    turnstileSiteKey: where.turnstileSiteKey,
    appleSignIn: APPLE_SIGN_IN,

    // Invite links always name the real domain, as the app's do (WEB_BASE).
    inviteBase: 'roundsapp.net/e/',

    // Text and count limits (app_config).
    limits: {
      title: 60,          // event_title_max_length
      placeName: 60,      // place_name_max_length
      address: 200,       // address_max_length
      note: 500,          // event_note_max_length
      displayName: 40,    // display_name_max_length
      slotLabel: 40,      // slot_label_max_length
      slots: 30           // slots_max_per_event
    },

    // Link codes: the app's 8 characters, hard to misread (no 0, O, 1, I or L).
    codeShape: /^[23456789ABCDEFGHJKMNPQRSTUVWXYZ]{8}$/,
    codeLength: 6,        // the sign-in email's code: 6 digits (supabase/config.toml, otp_length)

    requestMs: 10000,     // after this a request counts as failed
    turnstileWaitMs: 10000,
    resendAfterMs: 60000, // a new sign-in code after a minute (Sprint 4 note, decision 7)
    toastMs: 2800
  };
})(window.Rounds);
