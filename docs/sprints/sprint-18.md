# Sprint 18 · The website: make an event from roundsapp.net

Dates: Dec 10, 2026 (plan) to Dec 18, 2026 (close). Status: in progress. Built and merged into `dev`; waiting on Caleb's staging and phone steps. The pages reach the public only with the v2 release.

Plan: `docs/sprints/sprint-18-plan.md`, approved by Caleb on Dec 10, 2026 (Builds 1 to 8), Dec 13 (Builds 9 to 13) and Dec 13 (Builds 14, Done when 9). Parts:

| Part | Branch | Pull request | Note |
| --- | --- | --- | --- |
| A · Schema and server | `sprint-18/server` | [90](https://github.com/CalebTB/Rounds/pull/90), merged Dec 16 | `sprint-18-part-a.md` |
| B · The site | `sprint-18/site` | [117](https://github.com/CalebTB/Rounds/pull/117), merged Dec 17 | `sprint-18-part-b.md` |
| C · The guest page | `sprint-18/guest-page` | [116](https://github.com/CalebTB/Rounds/pull/116), merged Dec 17 | `sprint-18-part-c.md` |
| D · The app | `sprint-18/app-claim` | [118](https://github.com/CalebTB/Rounds/pull/118), merged Dec 18 | `sprint-18-part-d.md` |
| Close | `sprint-18/close` | this pull request | this note, `sprint-18-phone-steps.md` |

Each part note has the detail; this note keeps what a later sprint needs.

## What was built

- **The create flow on the website (Part B, lines 1 to 5, 7).** Create an event at `/create` (`SiteCreate`, `SiteCreatePhone`), the host's page at `/events/<CODE>` (`SiteHost`, `SiteHostPhone`) and Your events at `/events` (`SiteYourEvents`), from the Rounds Website preview, with no build step and no libraries. `web/js/store.js` reads and writes Supabase with the host's own token. The host signs in with the app's email code. The home page has Create an event, the One-offs band and its nav link again; confetti shows once, when the link is made. A start time only, and the app's 8-character code.
- **Limits and Turnstile (Part A, line 6).** The new `host` Edge Function checks Turnstile, then `web_create_event`: 5 events a day per account, 10 per network address (`app_config`).
- **The `/e/` link (Parts B and C, lines 4, 8, 12).** The guest page has the site's footer; a Pages Function (`functions/e/[code].js`) writes the event's name, and only the name, into the link preview. Get Rounds for Android waits behind `PLAY_PUBLIC`.
- **Keep this for the app (Parts A and C, line 9).** After answering, a guest proves an email with a 6-digit code (`guest` function's `send_code`, `check_code`); the guest row keeps it as `proven_email`. No account is made.
- **The app claims web answers (Parts A and D, line 10).** Automatically after every sign-in and each signed-in launch (`claim_web_answers()`, a confirmed email only), and through "Answered an invite on the web?" on Your profile with a code (`account_code`, `claim_web_answers_with_code`). A toast says how many came over.
- **Android's link (Part D, line 11).** The manifest opens `roundsapp.net/e/` in the app; `WEB_BASE` in `.env.android.json` is Caleb's.
- **The token out of URLs (Parts A, C and the close, line 13).** The guest page sends it in `X-Guest-Token` or the POST body. The close removed the `guest` function's `?token=` fallback.
- **Profiles with no birthday (Parts A and D, line 14).** A web-made profile has a name only; the app sends it to Your profile before it lands, and leaves the person out of birthday lists, tiles, cards and the calendar feed until then.

## What the close changed

- `supabase/functions/guest/handler.ts`: the GET reads the token only from `X-Guest-Token`; a `?token=` is ignored (Part A's and C's notes left this to the close). Tests and README follow.
- `web/e/index.html`: the guest page reads its Supabase project and Turnstile key from `/js/config.js`, as the create flow does. Before, it always asked the live project over https, so on Pages' preview of `dev` it would have looked for staging's events on the live project and said the link doesn't work. A must-fix found here, where the parts meet.
- `web/README.md`: the Sprint 18 pages, scripts, the Pages Function and what to fill in (Part B left it to the close).

## What was left out, and why

- Sign in with Apple on the web is built and hidden (`APPLE_SIGN_IN = false`) until its Services ID is set up (Part B, B4). Email sign-in covers Done when 1.
- `SiteInvite` and `SiteInviteAnswered` aren't built: Sprint 17's `/e/` page takes their place (plan).
- No boards for "Keep this for the app", "Answered an invite on the web?" or the claim's toast (Decided, Dec 12).
- Your profile doesn't fill in the name a web-made account already has (Part D).

## Schema changes

- `20261216235000_web_events_and_email_codes.sql`: the table `email_codes` (hashes only, deny-all, no grants); `event_guests.proven_email`; `rate_counts` kinds and ten `app_config` keys; `web_create_event`, `guest_send_code`, `guest_check_code`, `account_send_code`, `guest_preview` (service role); `claim_web_answers`, `claim_web_answers_with_code` (signed in); helpers `count_by_hash`, `clean_email`, `email_code_send`, `email_code_check`, `claim_guest_row` (nobody). `claim_guest` now shares `claim_guest_row`.
- `20261216235100_profiles_birthday_optional.sql`: `profiles_birthday_whole` (month and day both set or both empty); `calendar_feed` skips a crewmate with no birthday. The plan names it `20261213074800_…`; it was re-dated before merging.

## Decisions made along the way

All wait on Caleb unless marked. The part notes give each in full.

- **Part A:** A1 a `host` Edge Function of its own; A2 a profile may have no birthday (Caleb, Dec 13); A3 the automatic claim matches only a confirmed email; A4 `account_code` lives on `guest`; A5 wrong, expired and used codes read alike; A6 the preview read has one shared limit of 200 misses an hour; A7 a retried web event makes one event; A8 fixed `join_group` counting guest-page rows; A9 the account limit counts a hash of the account id; A10 the code email's words.
- **Part B:** B1 the project follows the page's address; B2 `/create/`, `/events/`; B3 the sign-in step's look; B4 Apple hidden; B5 "Hosted by" only when the name isn't known; B6 bring-list things added after the event is made; B7 Edit and Remove kept; B8 no sample invite link; B9 the top bar; B10 Your events' order; B11 a 5-minute preview cache; B12 `functions/` at the repository's root; B13 `forms.css`.
- **Part C:** C1 where "Keep this for the app" sits; C2 its words; C3 another email replaces the first; C4 store links from `site.js`, Play gated on `PLAY_PUBLIC`; C5 Open in Rounds still carries the token to the app; C6 three privacy lines (Caleb tried them on Dec 17); C7 the script stays inline.
- **Part D:** D1 the claim also runs at each signed-in launch; D2 it runs from the route gate; D3 someone with no group lands in the first one-off; D4 the row's place on Your profile; D5 no wait before a new code; D6 the words (Caleb approved, Dec 18); D7 a missing birthday held as 0 for a member; D8 the manifest's `/e/` prefix.
- **Close:** Z1 the guest page shares `web/js/config.js` with the create flow, so the project and the Turnstile key are named once.

## Names added or changed

In `docs/names.json` (Part A): the table `email_codes`, and the server functions listed under Schema changes. New app routes `/web-answers` and `/web-answers/code` (Part D). No renames.

## Known bugs and rough edges

- The Turnstile site key is still a placeholder in `web/js/config.js`, so making an event and answering on `/e/` can't pass Turnstile on staging until Caleb fills it in.
- "It works for 10 minutes" is in the words of the email and the page, not read from `email_code_minutes`.
- A host who opens the guest page in their own browser can answer as a guest (Part B).
- An all-day event made in the app gets a start time if edited on the web (Part B).
- The web pages' words live in each script, not one strings file (no build step).
- Part D's web answers toast can still be up when the onboarding tour's offer rises, if a slow claim lands as someone sets up a first group (found by the tour-1 close; Caleb's call, `docs/handoff/open-questions.md`).

## Done-when checks

1. **Someone with no app makes an event on a laptop, signs in, and gets a link to share.** Passed on the local stack (Part B's `tool/create_flow_check.cjs`), and by Caleb on his Mac on Dec 17. Staging: not run (phone steps 1).
2. **A friend opens that link on a phone and answers on Sprint 17's page.** Passed by Caleb on the local stack, Dec 17. Staging: not run (phone steps 2).
3. **The host sees the answer on the web page, and in the app after signing in with the same account.** The web half passed locally (Part B, and Caleb on Dec 17). The app half: not run (phone steps 1.4, 2.3).
4. **A script making events is refused once it passes the limit.** Passed: `web_events_and_email_codes_test.sql`, and `host/handler_test.ts` maps it to `too_many_events`.
5. **A friend proves their email, installs the app, signs in and lands with the one-off and answer; no account until then.** The pieces passed (Part A's database tests, Part C's page run, Part D's `web_answers_test.dart`). End to end: not run (phone steps 3).
6. **Hide My Email with "Answered an invite on the web?".** Passed with the fake repository (`web_answers_test.dart`). On a phone: not run (phone steps 4).
7. **An Android build's shared link is `roundsapp.net/e/<CODE>`.** Not run: needs `WEB_BASE` in `.env.android.json` (phone steps 5).
8. **The guest token appears in no URL the page requests.** Passed: Part C's Playwright run, Part A's `codes_test.ts`, and the close's test that a `?token=` alone is ignored.
9. **A web-made account is asked for its birthday and lands with its one-off; friends' lists don't show them before.** Passed: `web_made_profile_test.dart`, `crew_birthdays_test.dart`, `next_birthday_test.dart`. On a phone: not run (phone steps 1.4, 1.5).

## Checks at the close

- Database tests on a scratch Postgres with every migration: 98 files, 4,386 tests, all pass.
- `deno test`: `guest` 87 pass (one new), `host` 16 pass.
- The guest page in Chromium, served locally: plain http asks the local stack, the `dev` preview's address asks staging, roundsapp.net the live project; no script errors.
- `python3 scripts/check_all.py`: clean. `flutter analyze` and the full `flutter test`: on CI (no Dart changed in the close).
- Access audit (`/rls-audit`, Dec 18): no must-fix. Every table has row-level security and a policy; `email_codes` grants nothing; `proven_email` is readable by no app role (the host, guests and signed-out people get 42501); every new definer function sets `search_path`; the service-role, signed-in and nobody grants are as Part A says; wrong, expired and used codes answer alike; the automatic claim needs a confirmed email (run by hand); `guest_preview` returns the name only; no key that bypasses row-level security is in the repo. Its should-fixes, none blocking: code sends are capped at 3 an hour per email, so with 5 tries a code a guesser gets at most 15 tries an hour against a million codes; the preview's miss count can overshoot a little under load; `birth_year` can be set while month and day are empty; `web_create_event` restores its borrowed claims only on success, which is safe while nothing catches its errors.
- Review (`reviewer`, Dec 18): no must-fix. Nothing from "Not yet" is built; Builds 1 to 14 are there; the parts agree on paths, request shapes, the project each page picks and the origins; no file was changed by two parts; Part D's four You goldens were listed; no tour stop moved, and the new profile row sits on a screen the pick leaves out. Its should-fixes are the Turnstile key and staging's `WEB_BASE` (phone steps, "Before you start"), Apple on the web (open question), and the "10 minutes" words (known rough edge).

## Where the next sprint picks up

1. Caleb's staging setup and the phone steps (`sprint-18-phone-steps.md`).
2. `bday-1`, which could start once PR 118 merged.
3. 1.6.0 release prep; the website and guest page go public with v2.
