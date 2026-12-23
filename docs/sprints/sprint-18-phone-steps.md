# Sprint 18 · The website · phone steps

Every line of the plan's "Done when", on staging, with real phones and a laptop. Gathered by the close from the part notes (`sprint-18-part-a.md` to `sprint-18-part-d.md`); the Part B and C steps Caleb already ran on his Mac's local stack on Dec 17 are marked so.

The website reaches the public only with the v2 release. Until then these run on Pages' preview of `dev` (`https://dev.rounds-5v4.pages.dev`, called "the preview" below), which talks to staging. The links the pages hand out name `roundsapp.net`, which serves `main`, so on a phone swap `roundsapp.net` for the preview's address.

## Before you start

Done already (checked by the close on Dec 18):

- Staging has both Sprint 18 migrations, and the `guest` and `host` functions are deployed there with JWT checks off. A merge into `dev` deploys them (`supabase/config.toml`), so no `--no-verify-jwt` deploy by hand is needed; the close's own change to `guest` goes out the same way when it merges.

Yours, once:

1. **Turnstile's hostnames.** Live and staging each have a widget of their own (Dec 23), and both site keys are in `web/js/config.js`, where the guest page reads them too. In Cloudflare, Turnstile, the widget's Settings, Hostname management: the app's sign-in widget needs `roundsapp.net`, and "Rounds staging" needs `rounds-5v4.pages.dev`, which covers the `dev` preview.
2. **Staging's function secrets** (Supabase, the `staging-dev` branch, Edge Functions, Secrets): `TURNSTILE_SECRET_KEY` ("Rounds staging"'s secret; the same one goes in Authentication, Attack Protection), `RESEND_API_KEY`, and `WEB_BASE` = `https://roundsapp.net,https://dev.rounds-5v4.pages.dev`. Without the preview's address in `WEB_BASE` the preview's pages are refused; without the Resend key every code is refused ("Codes can't be sent right now").
3. **Pages:** Settings, Builds: the Root directory is empty (the repository's), and preview deployments are on for `dev`. If the Root directory is `web`, say so: `functions/` moves to `web/functions/`.
4. **Android:** add `"WEB_BASE": "https://roundsapp.net"` to `.env.android.json` on the Mac.
5. **Builds:** an iPhone build and an Android build against staging (`--dart-define-from-file=.env.staging.json`, with `WEB_BASE`).

## 1. A host with no app (Done when 1, 3, 9)

1. On a laptop, open the preview's `/create`. Fill in a name, next Saturday at 7 PM, a place, and a bring list with two things. The invite on the right follows every change. Tap Create and share the link. *(Local: passed Dec 17.)*
2. Sign in with an email no account has. Type the code from the email. Expect the event's page, confetti once, "Your event is ready", the link `roundsapp.net/e/<CODE>` and the two things. Copy link.
3. On a phone browser, open the preview's `/create` and `/events`: nothing runs off the side, and the top bar sits on one line.
4. On the iPhone, sign in to Rounds with the same email. Expect Your profile with no skip. Fill in your name and birthday and tap Continue: you land inside the event, and it's in the selector (Done when 3 and 9).
5. Before step 4's birthday is saved, sign in as another account in the same group on a second phone: Crew and the birthday lists open as usual and don't show the new person (Done when 9).

## 2. A friend answers on the page (Done when 2, 3)

1. On a phone without the app, open `https://dev.rounds-5v4.pages.dev/e/<CODE>`. Answer Going with a name. *(Local: passed Dec 17.)*
2. Back on the laptop, come back to the host's tab. Expect the name under Going.
3. In the app as the host: the event's Guests show the answer, and no email anywhere.
4. Scroll the guest page down: the site's footer (Help, Privacy, Terms, Child safety, Delete your account). Privacy has "Keeping a guest's answer for the app". No Google Play button yet (it waits for Play production).

## 3. The friend keeps it and installs the app (Done when 5)

1. On that guest page, under the answer: "Keep this for the app". Type an email you can read and tap "Send me a code". Expect "Check your email" naming it, and an email "<code> is your Rounds code" naming the event and nothing else about it.
2. Type a wrong code: "That code didn't work". Type the right one: the "Kept for the app" chip, and "Get Rounds and sign in with <email>" above the buttons. *(Local: passed Dec 17.)*
3. Close the tab and open the link again: still kept.
4. On a phone with no Rounds account for that email (a fresh install, or delete the app first), install the staging build and sign in with that email. Expect Your profile first, then to land with the one-off in the selector and the answer saved, and a toast "Your answer from the web came over." No account existed for them before this sign-in.

## 4. Hide My Email (Done when 6)

1. Answer the same event's link on a phone browser as another guest, and keep it for the app with a second email.
2. On the iPhone, sign in to Rounds with Apple, choosing Hide My Email.
3. On Your profile tap "Answered an invite on the web?", type the second email, tap Send code, and type the code from the email. Back on Your profile a toast says your answer came over, and the event is in the selector with your answer.

## 5. Android's link (Done when 7)

1. With `WEB_BASE` in `.env.android.json`, build Android, open a one-off you host, tap Copy invite link and paste it: it reads `https://roundsapp.net/e/<CODE>`.
2. Tap it in Messages on the Android phone: Rounds opens on the event. (App Links verify only for a build installed from Play; a local build opens it in the browser.)

## 6. Link previews (Builds line 8)

1. In Messages, send yourself the preview's `/e/<CODE>` link. Expect the event's name, "You're invited on Rounds" and the Rounds card.
2. On the laptop, Remove the event (confirm). Wait 5 minutes, send the link again: plain "Rounds". The guest page now says the event is off.

## 7. The limits and the token (Done when 4, 8)

Both passed without phones: the database tests refuse a sixth event a day from one account and an eleventh from one address (`web_events_and_email_codes_test.sql`), and the guest page's requests carry the token in a header or body, never a URL. Since the close the `guest` function ignores a `?token=` in the URL altogether. Nothing to do on the phone.

## 8. Again later

- **Sign in with Apple on the web**, once its Services ID is set up (`sprint-18-part-b.md`, "Sign in with Apple") and `APPLE_SIGN_IN` is on.
- **On roundsapp.net itself**, with the v2 release: the same steps against the live project, with the functions' secrets set there.
