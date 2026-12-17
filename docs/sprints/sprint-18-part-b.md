# Sprint 18 · Part B · The site

Built Dec 16, 2026 on `sprint-18/site`, pull request into `dev`. From `docs/sprints/sprint-18-plan.md`, Part B.

The close folds this note into `docs/sprints/sprint-18.md`. Keep it short and factual.

## What was built

- **Line 1.** Create an event at `/create` (boards `SiteCreate`, `SiteCreatePhone`), the host's page at
  `/events/<CODE>` (`SiteHost`, `SiteHostPhone`) and Your events at `/events` (`SiteYourEvents`), moved from the
  Rounds Website preview (the preview is the source) into `web/create/` and `web/events/`. No build step, no
  libraries. `/events/*` is rewritten to the one `/events` page (`web/_redirects`). Edit event is the same form at
  `/create?edit=<CODE>`.
- **Line 2.** `web/js/store.js` talks to Supabase instead of the browser's storage. Making an event goes through
  the `host` function; the event, `event_people`, the bring list, `my_one_offs`, `event_link`, `update_event`,
  `cancel_event`, `add_slot` and `remove_slot` are read and called with the host's own token, under the app's rules.
- **Line 3.** The host signs in at "Create and share the link" (and on Your events when signed out) with the app's
  own sign-in email: they type its 6-digit code (`web/js/auth.js`, `signin.js`). Sign in with Apple is built and
  hidden until it's set up (B4).
- **Line 4.** The link the host copies is `roundsapp.net/e/<CODE>`, the app's own link.
- **Line 5.** The home page has Create an event again (top bar, hero, the One-offs band, the closing), the One-offs
  band and its nav link. Confetti shows once, on the host's page, right after the link is made.
- **Line 6.** Making an event and sending a sign-in code each spend a Turnstile token (`web/js/turnstile.js`). The
  limits are Part A's; the page says "That's the most events you can make today" when one is hit.
- **Line 7.** The form has a date and a start time only: no end time, no all day. Times read in the viewer's zone.
- **Line 8, preview.** `functions/e/[code].js`, a Pages Function, writes the event's name into `/e/<CODE>`'s
  `og:title` and `<title>`, with the card image (`/og-image.png`) and "You're invited on Rounds", from the `guest`
  function's `?preview=` read. Anything else gets the plain Rounds preview (`functions/README.md`).

## What was left out, and why

- The footer on `/e/`, and everything else on the guest page: Part C.
- `web/README.md` is Part C's. The close adds `/create`, `/events` and `functions/` to its table.

## Schema changes

None.

## Decisions made along the way

- **B1.** Which project the pages ask follows their address (`web/js/config.js`): roundsapp.net the live one, any
  other https address (Pages' preview of `dev`) staging, plain http the local stack. Staging's address and
  publishable key are in the file; both are public. Default, waiting on Caleb.
- **B2.** The pages live at `/create/` and `/events/`: Pages adds the slash with a redirect, as it does for
  `/privacy`. Default, waiting on Caleb.
- **B3.** The sign-in step has no board. It takes the button's place on the form, in the page's own card, fields and
  buttons: email, then "We sent a 6-digit code to …", Sign in, "Send a new code" after a minute, "Use another email".
  The email's own link still opens the app's `/auth` page; on the web the code is what's typed. Default, waiting on
  Caleb.
- **B4.** Sign in with Apple is built (Auth's Apple page, back to the page that asked) and hidden behind
  `APPLE_SIGN_IN = false` in `web/js/config.js` until Caleb's steps below are done. So the return addresses are
  `/create/` and `/events/`, not only `/events` as the plan's note says. Default, waiting on Caleb.
- **B5.** "Hosted by" shows only while the account's name isn't known (signed out, or new on the web). Signed in with a
  profile, the field hides and the invite preview uses the profile's name, since `web_create_event` keeps an existing
  profile's name anyway. Default, waiting on Caleb.
- **B6.** `web_create_event` takes no bring list, so the things typed on the form are added with `add_slot` right
  after the event is made. If one fails, the host's page says so and the host adds it there. Default, waiting on
  Caleb.
- **B7.** The board's Edit event and Remove event are kept, on the app's own `update_event` and `cancel_event`.
  Remove cancels the event, so its words say what guests see: "Remove this event? Anyone who opens the link sees
  it's off. You can't undo this." Default, waiting on Caleb.
- **B8.** The band's "See a sample invite" link is gone: there's no sample event on the server. The sample card stays,
  with a real date a week or so out. Default, waiting on Caleb.
- **B9.** The home page's top bar is What's inside, One-offs, Help (all three hidden on a phone; Help is in the
  footer too), Your events (once signed in on that browser) and Create an event. On a small phone the bar's links
  don't wrap (`base.css`). Default, waiting on Caleb.
- **B10.** Your events lists the one-offs the account hosts and hasn't removed, soonest first, then past ones marked
  "Over", with "Signed in as …" and Sign out under them. The host's page reads again when the tab comes back into
  view; there's no live update. Default, waiting on Caleb.
- **B11.** The link preview's answer is cached at Cloudflare for 5 minutes, and the page never waits more than 1.5
  seconds for it. Default, waiting on Caleb.
- **B12.** The Pages Function sits in `functions/` at the repository's root, since Pages' output directory is `web`
  and its root directory the repository's. If the Pages project's root directory is `web`, it moves to
  `web/functions/` (Caleb to check, below). Default, waiting on Caleb.
- **B13.** The pieces 17.6 took out of the preview's `base.css` (fields, switch, toast, banner buttons) came back as
  `web/css/forms.css`, loaded only by the create flow's pages. Default.

## Names added or changed

None: no table or server function.

## For the other parts

- **Part C.** The Pages Function adds the `og:` and `twitter:` tags to `/e/<CODE>` and removes any the page already
  has, so `web/e/index.html` needs none. It sets `<title>` only for a live link.
- **Files outside Part B's list:** `web/css/base.css` (two lines: the top bar's links don't wrap), `web/js/dom.js`
  (`R.icon`, `R.clear` back from the preview), `web/_headers` (`/events` noindex), and `tool/` (the tests below).
- **The close.** `web/README.md` gains `/create`, `/events` and `functions/`. Steps for Caleb below.

## Before it works on staging (Caleb)

1. **Turnstile:** put the site key in `TURNSTILE_SITE_KEY` in `web/js/config.js` (live and staging), the same as
   `web/e/index.html`'s. The widget's hostnames need roundsapp.net and the `dev` preview's `*.pages.dev` address.
   If Supabase Auth's CAPTCHA is on, its secret must be the same widget's, since the sign-in code and the event
   share the page's one widget. Say if they're two widgets and the page will use two.
2. **The host function** on staging: deploy `host` and `guest` with `--no-verify-jwt`, and give `WEB_BASE` the `dev`
   preview's address (for example `https://dev.rounds-5v4.pages.dev`) beside roundsapp.net, after a comma.
3. **Pages:** check Settings, Builds, that the Root directory is empty (the repository's) and preview deployments
   are on for `dev`. If the Root directory is `web`, tell me and `functions/` moves.

## Sign in with Apple (Caleb, when wanted)

1. Apple Developer, Identifiers, Services IDs: a new one (for example `com.calebbyers.rounds.web`) with Sign in with
   Apple on, its primary App ID `com.calebbyers.rounds`, the domain `jyjgugcyfsbuqwtfzuqo.supabase.co` and the
   return URL `https://jyjgugcyfsbuqwtfzuqo.supabase.co/auth/v1/callback` (staging: `mzmephyzwvhkipmqjeql`).
2. A Sign in with Apple key (Keys, `.p8`), if the app's isn't to be reused.
3. Supabase, Authentication, Sign In / Providers, Apple: add the Services ID to the Client IDs (after the bundle id,
   with a comma) and paste the secret made from the key. Apple's secret lasts 6 months, so it needs making again
   twice a year ([Supabase docs](https://supabase.com/docs/guides/auth/social-login/auth-apple?platform=web)).
4. Supabase, Authentication, URL Configuration: add `https://roundsapp.net/create/` and
   `https://roundsapp.net/events/` to the Redirect URLs (staging: the `dev` preview's).
5. Set `APPLE_SIGN_IN = true` in `web/js/config.js`.

## Known bugs and rough edges

- Opening the guest page from the host's page, in the host's own browser, lets the host answer as a guest, as the
  preview did.
- An event made in the app as all day, edited on the web, gets a start time: the form has no all day.
- The words live in each script's `WORDS`, not one strings file: the site has no build step.

## Done-when checks

- **1. Someone with no app makes an event on a laptop, signs in, and gets a link to share.** Passed on the local
  stack: `tool/create_flow_check.cjs` fills the form, signs in with the emailed code from Mailpit, lands on
  `/events/<CODE>` with the link, sees two web answers arrive, opens Your events, edits the event (a new name, one
  thing off the bring list and one on) and removes it. Turnstile and Cloudflare's check are out of reach from the
  build container, so the widget is a stub there and the `host` call goes to `web_create_event` directly; the
  function's own tests cover the rest. On staging: the phone steps.
- **2. A friend opens that link on a phone and answers on Sprint 17's page.** Not run here: the link is the app's
  `/e/<CODE>`, unchanged, and the page is Part C's. Phone steps 3 and 4.
- **An `/e/` link pasted into Messages shows the event's name.** Passed under `wrangler pages dev web` against the
  local stack: a live link's page has its name in `og:title` and `<title>`, a removed or unknown one the plain
  preview, a name with `&`, quotes and `<` is escaped, and `/e/*` keeps `noindex`. `node --test
  tool/link_preview_test.mjs`: 7 pass. In Messages itself: phone step 5.

## Phone steps

On staging, once the steps above are done, with the `dev` preview's address (`https://dev.rounds-5v4.pages.dev`).

1. On a laptop, open `/create`. Fill in a name, next Saturday at 7 PM, a place, and a bring list with two things.
   The invite on the right follows every change. Tap Create and share the link.
2. Sign in with an email no account has. Type the code from the email. Expect your event's page, confetti once, "Your
   event is ready", the link `roundsapp.net/e/<CODE>` and the two things on the bring list. Copy link.
3. On a phone without the app, open `https://dev.rounds-5v4.pages.dev/e/<CODE>` (the copied link is the live
   domain's, which serves `main`). Answer Going with a name.
4. Back on the laptop, come back to the tab. Expect the name under Going. Then sign in to the app (staging build) with
   the same email: expect the one-off in the selector, and the app asking for a birthday first (Part D).
5. In Messages, send yourself the `pages.dev` link. Expect the preview to show the event's name and "You're invited
   on Rounds" with the Rounds card. Remove the event on the laptop, wait 5 minutes, send the link again: expect plain
   "Rounds".
6. On a phone browser, open `/create` and `/events`: nothing runs off the side, and the top bar sits on one line.

## Checks

- `python3 scripts/check_all.py`: clean.
- `node --check` on every script in `web/js/`: clean. `node --test tool/link_preview_test.mjs`: 7 pass.
- `tool/create_flow_check.cjs` on the local stack (every migration applied): passed, screenshots light, wide and
  phone width.
- `wrangler pages dev web` against the local stack: the preview, the `/events/*` rewrite and both pages' headers as
  above.
- `flutter analyze` and `flutter test`: not run, no Dart changed.
