# Sprint 18 · Part C · The guest page

Built Dec 17, 2026 on `sprint-18/guest-page`, pull request into `dev` (number in the PR). From `docs/sprints/sprint-18-plan.md`, Part C.

The close folds this note into `docs/sprints/sprint-18.md`. Keep it short and factual.

## What was built

All in `web/e/index.html`, the guest page Sprint 17 built from `V2GuestWebRsvp`, `V2GuestWebEvent` and their Wide twins.

- **Line 8, the footer.** The site's own footer (`web/css/footer.css`, the same links as every page: Help, Privacy, Terms, Child safety, Delete your account, © Caleb Byers) in place of the page's "© 2026 Rounds · Terms · Privacy" line. The page now loads `/js/site.js`, like `/join`.
- **Line 9, the page half: "Keep this for the app".** No board (Decided, Dec 12): the page's own field, button and chip, under the answer in the answered card. Three steps:
  1. An email field and "Send me a code" (`send_code`), with "Only you see it. <host> and the other guests don't."
  2. "Check your email": the 6-digit code (`check_code`), "Send a new code" and "Use another email".
  3. Kept: a "Kept for the app" chip, "With <email>. Only you see it." and "Use another email". Beside the store buttons, the app line becomes "Get Rounds and sign in with <email>. This event and your answer will be there, and so will the chat."
  A guest who already proved one sees step 3 on every visit (`guest_event`'s `guest.proven_email`). A guest who skips it loses nothing: the answer and Open in Rounds work as before.
- **Line 12.** "Get Rounds for Android" beside "Get Rounds for iPhone", from `js/site.js`, shown only once `PLAY_PUBLIC` is true. On an Android phone it comes first and is the primary button, as on `/join`.
- **Line 13, the page half.** The page's GET sends the guest token in the `X-Guest-Token` header, and every POST in its body. No request URL carries it.

## What was left out, and why

- The `guest` function's `?token=` fallback on GET (`supabase/functions/guest/handler.ts`) is Part A's file. Part A's note leaves its removal to the close, now that this page sends the header.
- No sprint 17 phone step changes, so `docs/sprints/sprint-17-phone-steps.md` is untouched.

## Schema changes

None.

## Decisions made along the way

- **C1.** "Keep this for the app" sits inside the answered card, between the answer and "The chat is in the app", so the proven email ends up written next to the store buttons. Its buttons are the quiet (secondary) style, so Get Rounds stays the card's one primary button. Default, waiting on Caleb.
- **C2.** The words, all on the page's `STRINGS.keep`: "Keep this for the app", "Add your email and we'll send you a code. Sign in to Rounds with that email later, and this event comes with you, answer and all.", "Send me a code", "Check your email", "We sent a 6-digit code to <email>. It works for 10 minutes.", "Check the code", "Kept for the app", and the refusals: wrong code "That code didn't work. Check it, or send a new one.", `too_many_codes` "That's a lot of codes. Wait an hour, then ask again.", `email_unavailable` "Couldn't send the email. Try again in a minute.", `not_configured` "Codes can't be sent right now. Your answer is saved, so try again later." Default, waiting on Caleb.
- **C3.** Proving a second email replaces the first, as the server does. While choosing another, "Keep the email I proved" goes back without changing anything. From the code step, "Use another email" keeps the typed email in the field, to fix a typo. Default, waiting on Caleb.
- **C4.** The page reads its store links from `js/site.js` (`APP_STORE_URL`, `PLAY_STORE_URL`, `PLAY_PUBLIC`) instead of its own `APP_STORE_URL`, so each is named once. Google Play is gated on `PLAY_PUBLIC`, not shown to the closed test's testers as `/join` does, because the plan keeps it hidden until production. Default, waiting on Caleb.
- **C5.** Open in Rounds still hands the token to the app as `rounds://e/<CODE>?g=<token>` (Sprint 17's claim). It is a link the app opens on the same phone, not a request to a server, so Done when 8 holds. Default, waiting on Caleb.
- **C6.** The privacy policy gains three lines (what is kept and why, Resend sending the codes, how long the email stays) and its date moves to December 17, 2026. Caleb reads a legal page's words before it merges (`web/README.md`); move the date to the merge day if it differs.
- **C7.** The script stays inline in `web/e/index.html`, as in Sprint 17: `/e/*` is rewritten to the page, so a file beside it would be rewritten too. It is about 1,470 lines now. A later change could move it to `/js/`, outside the rewrite. Default.

## Names added or changed

None.

## For the other parts

- **The close:** drop the `?token=` fallback in `supabase/functions/guest/handler.ts` (Part A's note).
- **Part D:** the page tells the guest to sign in to Rounds "with <email>". The automatic claim matches only a confirmed account email (A3), which an email sign-in always is.
- **Part B:** untouched: `web/e/`, `web/README.md`'s guest page section and the privacy page are the only files changed. The footer comes from `web/css/footer.css` and the store links from `web/js/site.js`, both read, not changed.

## Known bugs and rough edges

- "It works for 10 minutes" is written in the words, as in Part A's email, not read from `email_code_minutes`.
- Wherever `guest` runs without `RESEND_API_KEY` (or `MAILPIT_URL`), every code is refused as `not_configured`, and the page says codes can't be sent right now. Staging is like that until Caleb sets the key.
- On a computer with no App Store link yet, "The chat is in the app" has no button (Open in Rounds is for phones), as in Sprint 17.

## Done-when checks

- **8. The guest token appears in no URL the page requests.** Passed: a Playwright run against a fake `guest` function answered, loaded, sent and checked a code, claimed nothing and reloaded; none of the 8 requests had the token in its URL, every GET carried `X-Guest-Token`, and none had `?token=`. The real function's header and body reading is Part A's (`guest/codes_test.ts`).

Also tried in the same run: an empty and a bad email are refused on the page; the code step names the email and takes focus; a wrong code says so; "Send a new code" toasts; the right code (typed with a space) shows the kept chip and the app line with the lowercased email; "Use another email" then "Keep the email I proved" returns; a reload shows it kept; `not_configured` keeps the answer and explains; with `PLAY_PUBLIC` on, both store buttons show, Android first on a Pixel and iPhone first on a laptop; no sideways scroll at 200% on an iPhone SE; light and dark, phone and laptop.

## Phone steps

On the local stack, set up as "Before you start" in `docs/sprints/sprint-17-phone-steps.md` (steps 1 to 4). The page served over plain http talks to the local stack, and `supabase/functions/.env.example` already has `MAILPIT_URL`, so the code email lands in Mailpit (`http://127.0.0.1:54324` on the Mac). The same steps on roundsapp.net wait for the v2 release, with `guest` deployed and `RESEND_API_KEY` set on live.

1. On an iPhone, open Game night at mine's link in Safari (`http://<mac-address>:8000/e/?code=<CODE>`). Answer Going with a name.
2. Under the answer, expect "Keep this for the app" with an email field. Type an email you can read and tap "Send me a code".
3. Expect "Check your email" naming that email, and an email in Mailpit: "<code> is your Rounds code", naming the event and nothing else about it.
4. Type a wrong code: expect "That code didn't work". Type the right one: expect the "Kept for the app" chip, and "Get Rounds and sign in with <email>" above the buttons.
5. Close the tab and open the link again: still kept. Tap "Use another email", then "Keep the email I proved": back to kept.
6. Scroll down: the footer has Help, Privacy, Terms, Child safety and Delete your account. Tap Privacy: the "Keeping a guest's answer for the app" line is there.
7. In the app as Sam, open Game night at mine, Guests: the guest's answer shows, and no email anywhere.
8. Part D and the close carry on from here: install the app, sign in with that email, and find the one-off with the answer (Done when 5).

## Checks

- `python3 scripts/check_all.py`: clean (names, refs, Dart, release guards, push words, board shots).
- The page's script parses (`node --check`), and the Playwright run above had no script errors.
- `flutter analyze`, `flutter test`, `deno test` and the database tests: not run, no Dart, function or SQL changed. CI runs the full suites on the pull request.
