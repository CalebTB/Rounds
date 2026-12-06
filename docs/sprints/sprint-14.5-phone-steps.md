### Steps on real phones

Sprint 14.5 adds one migration, `20261206060533_hardening.sql`, and changes three things in the app: how chat loads, where the session is kept, and a Turnstile token on sign-in. Nothing on screen should look different.

The tests prove what a fake phone and the local database can:
- the limits, the photo cap and the join limit per address (`supabase/tests/`);
- the feed's 404 (`supabase/functions/ics/handler_test.ts`);
- a 1,500-message thread (`test/features/chat/chat_paging_test.dart`);
- the session carry-over (`test/core/auth/secure_session_storage_test.dart`);
- the token on each send (`test/core/auth/email_code_auth_test.dart`).

The steps below prove what only a phone and the live project can.

**Before you start**

1. Keep the **Sprint 14 build** on the iPhone, signed in as yourself, with a group that has an event whose chat holds well over 100 messages. To fill one, send 150 short messages from two phones, or ask friends to.
2. Do the dashboard steps 1 to 4 in `docs/sprints/sprint-14.5.md`: merge, the Auth settings, push the migration, deploy `ics`, and make the Turnstile widget. Leave CAPTCHA off.
3. Build Sprint 14.5 in **profile** mode with `.env.live.json` plus `TURNSTILE_SITE_KEY` (the widget's site key) and `WEB_BASE=https://roundsapp.net`.

**1. Updating keeps you signed in.**
1. Install the Sprint 14.5 build over the Sprint 14 build. Don't delete the app first.
2. Open it. Expect Home, signed in, with no Welcome and no sign-in screen.
3. Close it from the app switcher, open it again, and expect Home again.

**2. Reinstalling signs you out.**
1. Delete Rounds from the phone, then install the same build again.
2. Expect Welcome, not Home, even though the Keychain still holds the old session.
3. Sign in again, the way you normally do, for the steps below.

**3. A long chat opens on the newest and loads the rest.**
1. Open the long chat. Expect the newest message at the bottom, straight away.
2. Scroll up steadily to the very first message. Expect older messages to appear before you reach the top, with no jump, no gap and no message shown twice.
3. Have a friend send a message while you're scrolled up. Then scroll back down: the message is there, and it rose in once.
4. With you at the bottom, have them send two more. Each rises in once, and nothing already on screen fades in again.
5. Turn on Airplane mode, scroll up as far as you can, then turn it off and scroll again. Older messages carry on loading.

**4. An old chat's copy is gone after its clear day.**
1. Pick an event whose chat clears today or has cleared. Its page says "The chat was cleared on …".
2. With Airplane mode on, close and reopen Rounds, then open that chat. Expect no old messages from the phone's copy.

**5. Sign-in sends a token, with CAPTCHA still off.**
1. Sign out (Settings). Sign in with email: Send link, then type the code. It works as before, with at most a short wait on the button.
2. On Check your email, wait for Resend and send again. It works.
3. In Cloudflare's Turnstile analytics for the widget, expect solved challenges from these sends.

**6. Ship, then switch CAPTCHA on.**
1. Ship this build to friends, and wait until they've updated.
2. Turn on CAPTCHA (Turnstile, with the widget's secret) in Supabase Auth, and lower the sign-in rate limit.
3. On your phone, sign out and sign in with email. It works.
4. Sign in with Apple. It works, since Apple isn't checked for a token.
5. Sign in with the reviewer's email and password. It works.
6. Check that a sign-in with no token is refused. Ask Claude to run this probe against live: one `POST /auth/v1/otp` with no token, to a throwaway address. Expect `captcha_failed`.

**7. The limits don't get in the way of normal use.**
1. In a chat, send 20 messages quickly. All are sent.
2. Add a profile photo, and replace it a few times. It works; the cap is 5 files in your folder at once.
3. Subscribe to the calendar feed again from Settings. Your calendar still shows the events.
4. Open the feed's address with one character changed. Expect a 404.

**Android:** on hold. When it's back, repeat 1 to 3 and 5. Also confirm a release build still reaches Supabase, since the release manifest has no INTERNET permission of its own.
