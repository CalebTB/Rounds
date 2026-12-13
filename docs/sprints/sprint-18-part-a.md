# Sprint 18 · Part A · Schema and server

Built Dec 13, 2026 on `sprint-18/server`, pull request 90 into `dev`. From `docs/sprints/sprint-18-plan.md`, Part A.

The close folds this note into `docs/sprints/sprint-18.md`. Keep it short and factual.

## What was built

- **Line 6.** Making an event from the website is limited to 5 a day per account and 10 a day per network address
  (`web_events_*` in `app_config`). The new `host` Edge Function checks Turnstile before anything is made.
- **Line 7.** A web event has a start time only, and its link code is the app's 8 characters (`create_event` and
  `event_link`, unchanged).
- **Line 9, server half.** The `guest` function's `send_code` and `check_code` actions. "Keep this for the app" emails a
  6-digit code for the browser's guest row, and a right code keeps the email on the row as `event_guests.proven_email`.
- **Line 10, server half.** `claim_web_answers()` claims every web answer proven with the signed-in account's confirmed
  email. The `guest` function's `account_code` action plus `claim_web_answers_with_code(email, code)` cover an account
  whose email differs, such as Hide My Email. Both move a guest row exactly as `claim_guest` does, through one shared
  helper, and return the event ids they claimed.
- **Line 13, server half.** The `guest` function reads the token from the POST body or an `X-Guest-Token` header, and
  its CORS rules allow that header.
- **Part B's preview read.** `GET guest?preview=<CODE>` returns an event's name and nothing else, with its own limit, so
  Cloudflare's address doesn't spend Sprint 17's per-address miss limit (the plan's note under Part B).

No screens: Part A has no boards.

## What was left out, and why

- The `?token=` fallback on `GET guest` stays until Part C's page sends the header. The close, or the first change after
  Part C merges, removes it (`handler.ts`, one line).

## Schema changes

`20261213072106_web_events_and_email_codes.sql`, and `20261213074800_profiles_birthday_optional.sql` (A2). The
plan gives Part A one migration. The second came from Caleb's answer after the first was committed, and a committed
migration isn't edited.

The first:

- **New table** `email_codes`: one live code per guest row or per account, kept as hashes only. Row-level security is
  on, with a deny-all policy and every privilege revoked. Only server functions read it.
- **New column** `event_guests.proven_email`: lowercase and trimmed, only on an unclaimed row, never granted to the app.
  The guest's own page sees it through `guest_event`; the host doesn't.
- **New server functions:** `web_create_event`, `guest_send_code`, `guest_check_code`, `account_send_code` and
  `guest_preview` (the service role only, for the Edge Functions); `claim_web_answers` and
  `claim_web_answers_with_code` (signed in); `count_by_hash`, `clean_email`, `email_code_send`, `email_code_check` and
  `claim_guest_row` (helpers nobody may call).
- **Changed:** `claim_guest` (now calls `claim_guest_row`, the same behaviour), `guest_event` (adds the guest's own
  `proven_email`), `join_group` and `guest_address_limit` (each prunes and counts only its own kinds), the
  `rate_counts` kind checks, and `app_config`'s ten new keys.
- **The second** replaces `profiles_birthday_unless_deleted` with `profiles_birthday_whole` and changes
  `calendar_feed` to skip a crewmate with no birthday.
- **Errors:** no new SQLSTATE. A web limit is RD047 with the kind as its detail, a bad email is 23514
  `invalid_email`. RD061 is still the next free code.

## Decisions made along the way

- **A1.** A new `host` Edge Function, rather than an action on `guest`: it has its own caller (a signed-in host, not a
  token holder) and its own CORS headers. It shares `guest`'s Turnstile, address, account and CORS files. Default,
  waiting on Caleb.
- **A2.** A profile may have no birthday yet. Caleb, Dec 13 (he chose this over asking for it on the website). A new
  host without a profile gives only a name with the form, and `web_create_event` makes the profile with no birthday.
  The app asks for it later. The database rule is now "month and day both set, or both null"
  (`profiles_birthday_whole`), and the calendar feed leaves out a crewmate with no birthday. This needs app work that
  no part of the plan has yet: see "For the other parts".
- **A3.** The automatic claim matches only an email Supabase Auth has confirmed (`email_confirmed_at`). Default,
  waiting on Caleb.
- **A4.** The account code action sits on the `guest` function (`account_code`), with the caller's access token, so
  every code email goes out from one place. Default, waiting on Caleb.
- **A5.** `claim_web_answers_with_code` answers `{"status": "wrong_code"}` for a wrong, expired or used code, alike, or
  `{"status": "claimed", "event_ids": [...]}`. A right code with nothing to claim is `claimed` with no ids. Default,
  waiting on Caleb.
- **A6.** `guest_preview` has one shared limit of 200 misses an hour (`guest_preview_misses_*`), since it can't see the
  visitor's address. Over it, every preview is the plain one; the page itself still works. Default, waiting on Caleb.
- **A7.** A web event retried with the same id by the same host returns the same event and counts nothing, so a
  retried send never makes two. Default, waiting on Caleb.
- **A8.** Fixed a Sprint 17 bug: `join_group` counted the guest pages' address rows as wrong invite codes. Each limit now
  counts and prunes only its own kinds, with a test. Default, waiting on Caleb.
- **A9.** The account limit is counted on a hash of the account id, not `user_id`, so `check_rate`'s hourly prune can't
  cut its day short. Web events don't count towards the app's own event limit. Default, waiting on Caleb.
- **A10.** The code email: subject "<code> is your Rounds code", the event's name for a guest, "It works for 10
  minutes", from `Rounds <no-reply@mail.roundsapp.net>`. Default, waiting on Caleb.

## Names added or changed

In `docs/names.json`: the table `email_codes`, and the server functions `count_by_hash`, `clean_email`,
`email_code_send`, `email_code_check`, `claim_guest_row`, `claim_web_answers`, `claim_web_answers_with_code`,
`guest_send_code`, `guest_check_code`, `account_send_code`, `web_create_event` and `guest_preview`.

## For the other parts

- **Part B.** `POST /functions/v1/host`, `{"action": "create", "turnstile", "event", "host"}` with
  `Authorization: Bearer <access token>`. It returns `{"status": "made", "event_id", "code"}`; share
  `<WEB_BASE>/e/<code>`. `event` is `{id?, title, starts_at, time_zone, place_name?, address?, note?, bring_list_on?}`.
  `host` is `{name, birth_month?, birth_day?}` and is read only when the account has no profile (A2). The refusals are in
  `supabase/functions/host/README.md`. The host's page and Your events read through the REST API with the host's token:
  the event, `event_people`, the bring list and `my_one_offs`, under the existing rules. The `/e/` preview calls
  `GET /functions/v1/guest?preview=<CODE>`.
- **Part C.** `GET guest?code=<CODE>` with header `X-Guest-Token`. `POST guest` takes the token in the body for every
  action. "Keep this for the app" is `{"action": "send_code", "code", "token", "email"}` then
  `{"action": "check_code", "code", "token", "email", "email_code"}`, which answers `proven` or `wrong_code`.
  `guest_event`'s guest object now has `proven_email`, so the page can show that it is kept. New refusals:
  `invalid_email` 422, `too_many_codes` 429, `email_unavailable` 502.
- **The app, for A2 (not yet in any part).** A profile with no birthday breaks the app today: the You and Crew
  repositories read `birth_month` as a whole number. Before Part B's website signs anyone up, the app needs to read a
  missing birthday, leave that person out of birthday lists, and ask for it after sign-in (the setup redirect sends a
  profile with no birthday to the birthday step). The coordinator adds this to the plan.
- **Part D.** `rpc/claim_web_answers` (no arguments) returns the claimed event ids. For another email:
  `POST /functions/v1/guest` `{"action": "account_code", "email"}` with the access token, then
  `rpc/claim_web_answers_with_code` `{email, code}`, which returns `{status, event_ids}` (A5). RD001 means not signed
  in, RD002 means no profile yet: run the claim after the profile step.
- **Chat piece 1** (PR 85) replaces the same `rate_counts_kind_known` check. This migration's list already includes its
  `reactions` kind. Whichever merges second takes the later timestamp and keeps both lists. Both change the definer list
  in `supabase/tests/crew_access_test.sql` too.
- **Files outside Part A's.** `supabase/config.toml` (`[functions.host] verify_jwt = false`) and
  `supabase/functions/.env.example` (`MAILPIT_URL`).
- **The close.** Caleb deploys `guest` and `host` with `--no-verify-jwt` and sets `RESEND_API_KEY` on staging. Drop
  the `?token=` fallback once Part C is in.

## Known bugs and rough edges

- The code email's "10 minutes" is written in the words, not read from `email_code_minutes`.
- Turnstile couldn't be reached from the build container, so the `host` function's full path ran with the SQL call made
  directly. Its handler tests cover Turnstile with a fake.

## Done-when checks

- **4. A script making events is refused once it passes the limit.** Passed:
  `web_events_and_email_codes_test.sql` makes 5 from one account then gets RD047 `web_events_account`, and 10 from one
  address then RD047 `web_events_address`. The `host` function maps it to `too_many_events` 429 and checks Turnstile
  first (`host/handler_test.ts`).
- **8, server half. The guest token appears in no URL the page requests.** Passed: the `guest` function takes it from
  the body or the `X-Guest-Token` header (`guest/codes_test.ts`), and ran on the local stack with the header.

## Phone steps

None for Part A. Its server pieces are checked on phones through Parts B, C and D and the close.

## Checks

- Database tests: 86 files, 3,610 tests, all pass, after a fresh `supabase start` applied every migration.
- `deno test`: `guest` 86 pass, `host` 16 pass.
- On the local stack: a web event made and shown in `my_one_offs`; a guest code sent to Mailpit, a wrong code refused, a
  right one proven; the account claimed it with `claim_web_answers`; the account code path; the host refused on
  `proven_email`.
- Access audit: every public table has row-level security, every definer function sets `search_path`, the new helpers
  can be called by nobody, `email_codes` grants nothing to the app, and `supabase db advisors --type security` finds no
  issues.
- `check_all`: clean. `email_codes` and `event_guests.proven_email` were added to the spec's data model as Caleb's
  edit (his yes, Dec 13).
- `flutter analyze` and `flutter test`: not run, Flutter isn't installed in the build container, and no Dart changed.
