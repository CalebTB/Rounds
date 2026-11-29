# Sprint 4 · Sign-in for real

Dates: Nov 29 to (in progress). Status: in progress.

## What was built

(Filled in as the sprint goes.)

## What was left out, and why

- Sign in with Apple, the link in the email, Opened an invite link, Allow notifications, the web invite page, and Motions 1 and 2: the sprint's "Not yet" line.

## Schema changes

- `20261129184527_limit_invite_code_guesses.sql`:
  - adds `invite_code_attempts` (`id`, `user_id`, `attempted_at`), with row-level security on, every privilege revoked and one policy that refuses everything;
  - adds two limits to `app_config`;
  - replaces `join_group`: after 10 misses in an hour it refuses with RD014 `too_many_code_tries`, and a wrong code returns null. The next free code is RD015.
- Tests: `join_group_limit_test.sql`, `invite_code_attempts_test.sql` and `new_account_test.sql` (an account made by an emailed code, checked against every table and function). `supabase test db`: 1,074, up from 977.
- `supabase/config.toml` (local only):
  - `local_smtp` is back on;
  - codes are 6 digits, last 600 s, and can be sent again after 60 s;
  - `email_sent` is 30.
- `supabase/templates/` has code-only `magic_link` and `confirmation` emails. Live needs both set, because a new address gets `confirmation` when confirmations are on.
- `/rls-audit`, Nov 29: no failures.

## Decisions made along the way

Asked of Caleb on Nov 29, before building:

1. **The words say "code" until the link comes.** The boards say "Send link" and "We'll send a link and a 6-digit code", but the email's link is Sprint 13's. Until then the screens say "Send code" and "We'll send a 6-digit code", and the email carries the code alone. The code keeps a marked place for the link (`Sprint 13` in its comment), and Sprint 13 brings back the boards' words. (Caleb, Nov 29.)
2. **Apple and Google: groundwork, no buttons.** Sign-in methods sit behind the auth interface as a list, with a place for Apple and Google and a switch in the app config. No button shows until its method works, so nobody taps a dead one. Google sign-in is new to the plan: no board draws it yet. (Caleb, Nov 29.)
3. **Welcome has two buttons,** Continue with email and Log in. `MvpWelcome` and `MvpLogin` draw Continue with Apple, which is "Not yet".
4. **No Terms and Privacy line on Welcome** until those pages exist. TestFlight's review for outside testers may ask for a privacy policy address, which would live on the new domain.
5. **A limit on wrong invite-code guesses** (Sprint 1, decision 13): a small `invite_code_attempts` table, and after 10 misses in an hour `join_group` refuses with RD014, shown as "too many tries".
6. **A lapsed session shows `MvpSysSignedOut`** ("You've been signed out", Sign in again). A sign-out you chose goes to Welcome.
7. **Code timing:** 6 digits, a code lasts 10 minutes, and a new one can be asked for after 60 seconds.
8. **Too many tries on the email screen** counts down 2 minutes, as `MvpEmailLimit` draws it.
9. **Open mail app** opens Mail on iPhone and the email app on Android, through a few lines of native code and no new package.
10. **Apple's reviewer** signs in with a password: entering the reviewer's address (in the app config) shows a password field in place of sending a code. Caleb gives Apple the password in the review notes. The account starts with no group, so it never sees the friends' group.
11. **"Sign in as" stays in development and profile builds,** as a link under Welcome. A release build can't reach it.
12. **Sprint 1's `.maybeSingle()` reads** are fixed here, read as a list of one as Events does.
13. **Changes on the live project wait for Caleb's word on the day:** turning sign-ups on, the sender's SMTP settings and the code timing, removing the test people's groups and then the test people, and pushing Sprint 3's and this sprint's migrations.
14. **Leaked-password protection stays off.** It guards passwords, and only the reviewer has one.

Made while building, within the rules:

15. **A wrong invite code returns null instead of raising RD004.** A raised error rolls back the miss it just recorded, so the limit could never trip. RD004 stays reserved and is never reused. The app reads null as "code not found".
16. **The guess limit counts per account.** Each miss first clears the caller's own misses older than the hour, so nobody keeps more than 10 rows. Someone who makes new accounts gets 10 guesses each; Supabase's own sign-in rate limits are the cap on that. The limits are `invite_code_misses_max_count` and `invite_code_misses_window_minutes` in `app_config`.
17. **Wrong and expired codes are told apart on the phone.** Supabase answers both with `otp_expired` (checked against the local stack). A code counts as expired 10 minutes after it was sent, by the phone's clock, or when the phone has no record of sending one.
18. **Sign out stays in development and profile builds only,** now for real accounts too. A release build has none until Sprint 11, as the plan has it.
19. **`invite_code_attempts` isn't in the spec's data model yet,** so `check_refs.py` fails until Caleb adds its row on claude.ai and the copy is refreshed. The row to add is below, under Names.
20. **A wrong code typed within the resend minute** shows a disabled "Try again in 0:24" where `MvpCodeWrong` draws a live "Send a new code". The server refuses a resend inside the minute (decision 7), and a live button that only fails would be worse. The words come from `MvpEmailLimit`. It is the same button once the minute is up.
21. **The code boxes' gaps close from `space-2` to `space-1`** only when `space-2` would leave a box narrower than its digit. In the tests that happens only at 320 wide and the largest text. If even that isn't enough, the digit shrinks. No board draws this; it follows the no-fixed-widths rule.
22. **The brand lockup's gap is now `space-1 × 1.5`**, as `MvpHome` and `MvpSysSignedOut` draw it, where it was `space-1` since Sprint 0. Home's top bar moves by 2 pt.
23. **Sign in again goes to Welcome** (decision 6). `MvpSysSignedOut`'s link goes to Log in. Caleb to choose.
24. **The setup screens fade in after the code is accepted.** Motion 4 draws a push, but the setup places are fade pages that replace the stack. The router waits about 950 ms so the mint wave and tick finish first.

## Names added or changed

- Table `invite_code_attempts`, in `docs/names.json`. It needs this row in the spec's data model, after `group_invites`:

  `| invite_code_attempts | id, user_id, attempted_at | One row per wrong invite code. Nobody reads or writes it but join_group. After 10 misses in an hour, joining is refused until the oldest ages out. |`

## Known bugs and rough edges

## Done-when checks

## Where the next sprint picks up
