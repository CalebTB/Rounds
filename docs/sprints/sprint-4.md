# Sprint 4 · Sign-in for real

Dates: Nov 29 (planned Dec 12 to 14). Status: finished in code, waiting on Caleb: the live project, the bundle ID, TestFlight and the phone steps.

## What was built

- **Real sign-in** (`lib/core/auth/`), behind the same `AuthService` the stand-in used, so no feature changed:
  - `EmailCodeSignIn` (`email_code_auth.dart`) sends and checks a 6-digit emailed code with Supabase's `signInWithOtp` and `verifyOTP`, and maps its errors by code and status to `SignInProblem`;
  - `code_sends.dart` keeps the phone's record of each send, for the resend minute and for telling expired from wrong (decision 17);
  - `sign_in_method.dart` lists the ways in: email now, Apple and Google switched off in `AppConfig` (decision 2);
  - `session_lapse.dart` tells a sign-out you chose from one you didn't, as `sessionStateProvider` (signedIn, signedOut, lapsed). It reads the `signOutReason` that gotrue puts on a refused refresh;
  - the reviewer's password path, for the address in `REVIEWER_EMAIL` only (decision 10);
  - "Sign in as" and the test people behind compile-time `kReleaseMode` guards (decision 11), checked by the new `scripts/check_release_guards.py`.
- **Code entry** (`lib/core/widgets/code_entry/`, `AppCodeEntry`), from Motion 4 (`MotionCode`), `MvpCode`, `MvpCodeWrong` and `MvpCodeExpired`:
  - six boxes over one field on the phone's number keyboard, with the one-time-code autofill and paste;
  - it checks the code itself at the sixth digit;
  - the shake and haptic on a wrong code, and the mint wave and tick on a right one;
  - with Reduce Motion, a crossfade.
- **Welcome** (`MvpWelcome`): the wordmark, the line, Continue with email and Log in. In development and profile builds, "Sign in as a test person" under them.
- **Sign in and Log in** (`MvpEmail`, `MvpEmailError`, `MvpEmailLimit`, `MvpLogin`): one screen with two headings, with the invalid-email field error (Motion 15) and the too-many-tries countdown. The reviewer's address moves to a password step.
- **Check your email** (`MvpCode`, `MvpCodeWrong`, `MvpCodeExpired`): waiting with the resend countdown, wrong code, expired, Send a new code, Open mail app and Use a different email.
- **Open mail app** (`lib/core/mail/`): Mail on iPhone through `url_launcher`, and the email app on Android through a channel in `MainActivity.kt` (decision 9).
- **Signed out** (`MvpSysSignedOut`): shown on a lapsed session. Sign in again goes to Welcome.
- **Router:** a signed-out person lands on Welcome, and the "Sign in as" route exists only outside release. One `routeGateProvider` combines the session, the setup stage and the short wait after a right code (decision 24). The code route carries the address in its query.
- **The invite-code guess limit** on Join: RD014 shows "Too many wrong codes. Try again in an hour."
- **Sprint 1's `.maybeSingle()` reads** in the crew and profile repositories now read a list of one and keep the refused read's SQLSTATE (decision 12).
- **Shared components gained:**
  - `AppButtonTone.onPlum` and `.quiet`;
  - `AppTopBar.back` and `.brand`;
  - `AppTextField.errorIsValue`;
  - `ErrorState.action`;
  - the mail icon.
  Each defaults to the old behaviour.
- **Native builds compile:** Android debug and release, and iOS for the simulator. The release Android build's compiled code has no test-people addresses and no "Sign in as" screen.

## What was left out, and why

- Sign in with Apple, the link in the email, Opened an invite link, Allow notifications, the web invite page, and Motions 1 and 2: the sprint's "Not yet" line.
- Continue with Apple on Welcome and Log in, Log in's "or" divider and the Terms line (decisions 2 to 4), though the boards draw them.
- The real bundle ID, TestFlight, Play's internal track, the live sender, and every change on live. Each waits on Caleb: his accounts, his domain or his word (decision 13).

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

- **`check_refs.py` fails until the spec has `invite_code_attempts`** (decision 19), and so do four `selftest.py` cases and CI's guards job.
- **A revoked session keeps working for up to an hour,** until its access token runs out. That's how Supabase works.
- **Signing out offline** signs you out on the phone but still shows the "sign-out failed" toast. This happens in development builds only, since release has no Sign out.
- **The local stack won't start as linked:** `supabase/.temp/rest-version` pins a PostgREST `v17.1` image no registry has. Move it aside for `supabase start` and resets, then put it back. Re-linking may refresh it.
- **Crew's local-stack test** passes only twice an hour without a reset, because of the guess limit. Its header says so now.
- **Open mail app's Kotlin** compiles, but hasn't run on a phone.
- **The bundle ID is still `com.example.rounds`.**
- **"Your plans and balances are safe"** on the signed-out screen is the board's line, but Money isn't built yet.

## Done-when checks

Checked in tests on Nov 29, against the local stack, where sign-in emails land in its test inbox (Mailpit). Not yet run on real phones, on the live sender or in a release build.

| Done when | Result | How it was checked |
| --- | --- | --- |
| Two phones with two addresses outside your Supabase team each get a code within a minute and sign in | Passed in tests on the local stack; **not run on real phones or the live sender** | `test/local_stack/email_code_local_stack_test.dart` (6) drives the real `EmailCodeAuth` on a real `SupabaseClient`: a code sent to a new `new-<random>@example.test` address lands in Mailpit, sent to the tidied address. It holds exactly one 6-digit code and nothing that could be tapped as a link: no anchor, no `href`, no address (decision 1). The code signs in a new account with its address confirmed, and the sign-in is heard by the app. Also checked there: the reviewer's password signs in with no email, and a wrong one is `wrongPassword`. The live sender, and addresses outside the Supabase team, only a phone can show. Phones: steps 2 to 5 |
| A wrong code, an expired code and a too-soon resend each show their own state | Passed in tests; **not run on real phones** | Local stack, against Supabase Auth itself: a wrong code is `wrongCode`. Past its 10 minutes by the phone's clock (a fake `Clock`), the same wrong code is `expiredCode`. The right code still signs in after both. A second send within the minute is `resendTooSoon`, with the rest of the minute, and sends nothing. The same address from a phone with no record of the first send is refused by Supabase's own 60 seconds as `tooManyTries`, with 2 minutes, and sends nothing either (one email in Mailpit). Unit: `email_code_auth_test.dart` and `code_sends_test.dart` (the timings by a fake `Clock`). Screens: `code_screen_test.dart` has the wrong, expired, resend-countdown, too-soon-from-Supabase and too-many states, `email_screen_test.dart` the too-many and too-soon sends, `sign_in_sizes_test.dart` each at three widths and three text sizes, and `code_entry_test.dart` Motion 4 with Reduce Motion. The expired state on a real phone waits out a real 10 minutes. Phones: steps 2 and 4 |
| Closing and reopening the app keeps you signed in | Passed in tests, as far as it runs without a phone; **not run on real phones** | `test/local_stack/cold_start_local_stack_test.dart` (3) starts Supabase as `main.dart` does (`Supabase.initialize` with the address and the publishable key) and reads the app's own providers with nothing replaced, followed as the router follows them. A session signed in by an emailed code is kept in the phone's preferences (a stand-in on the plugin's own channel). The app is closed, everything in memory goes, and the next start restores the same account, signed in and past Welcome (on Join, with a profile and no group). Supabase Auth takes the restored session, and its refresh token gets a new one. With nothing kept, the start is Welcome. A kept session revoked on the server still opens signed in, and lapses to the signed-out screen at its next refresh. Unit: `session_lapse_auth_test.dart` and `signed_out_screen_test.dart`. The phone being killed and started by its system, and its own storage, only a phone can show. Phones: steps 6 and 7 |
| Every earlier test on who can read what still passes with real accounts | Passed in tests | `supabase db reset --local`, then `supabase test db`: 1,074 in 28 files, every Sprint 1 to 3 file included. The audit's gap X1, an emailed-code account checked with the token Supabase Auth really issues: `test/local_stack/new_account_local_stack_test.dart` (5). Sam, Jordan, Riley and Casey are in The Usuals with a drawn swap, and Sam reads a row of every table, so there is something to leak. A new address signed in by its emailed code reads no row of any table over the REST API: no group, members, invites, events, RSVPs or Secret Santa rows (`app_config` aside), and `invite_code_attempts` is refused whole. Through the app's repositories it is in no group, can't read the group's invite, and can't load or draw the swap. It makes a profile, then reads that one profile and still nothing else. Every earlier local-stack test (Sprint 1 to 3, 37) still passes. Phones: step 4.6 |
| The friends' build has no "Sign in as" list, and the live project has no test people | "Sign in as" passed in checks; **the build and live not checked yet** | `scripts/check_release_guards.py`, run by `check_all.py`, builds nothing. It reads `lib/` for every use of the stand-in outside its folder: the Sign in as screen, its link and route, the test people, their password and `TEST_PEOPLE_PASSWORD`. Each must sit inside its listed `kReleaseMode` guard (a ternary, a block that returns or throws first, or a flag that switches the element). A use anywhere else, or a guard that's gone, fails, and so does a `kReleaseMode` of the app's own. `scripts/selftest.py` breaks each guard in turn, among its 12 release-guard cases. `test/core/navigation/release_build_routes_test.dart` (2): with Sign in as not offered, as in a release build, the router has no route to it at all, not one that is sent away from. With it offered, the route is there. The TestFlight build, and the test people on live, are Caleb's. Phones: steps 1, 10 and 11 |

The last runs, on Nov 29:
- `supabase db reset --local`, then `supabase test db`: 1,074 passed.
- `flutter test --tags local_stack --run-skipped test/local_stack`: 51 passed on a freshly reset database. The new files are `email_code_local_stack_test` 6, `new_account_local_stack_test` 5 and `cold_start_local_stack_test` 3. Sprint 1 to 3's are `crew_flow` 11, `events_flow` 13 and `santa_flow` 13. The new files send six emails a run. The local stack allows 30 an hour (`email_sent`), so about four runs an hour.
- `flutter test test/core/navigation/release_build_routes_test.dart`: 2 passed. A plain `flutter test test/local_stack` skips the six local-stack files, as CI does.
- `python3 scripts/check_release_guards.py`: clean. `selftest.py`: the 12 release-guard cases pass. Its four other failures are `check_refs.py`'s, decision 19's row that isn't in the spec yet.
- `flutter analyze` on the new and changed test files: no issues.
- To start the local stack, `supabase/.temp/rest-version` (v17.1, an image this computer doesn't have) was moved aside for `supabase start` and `supabase db reset`, then put back.

**Found while testing:**
- **Crew's local-stack test no longer passes three times in an hour without a reset.** "A mistyped code" sends four wrong codes as Alex each run. On the third run within the hour, the invite-code guess limit (decision 5) refuses with RD014, and the test fails on `tooManyCodeTries`. The limit is working; the file's "It passes again without a reset" is now true only twice an hour. `supabase db reset` clears it.
- **A revoked session keeps reading until its access token runs out.** Revoked on the server, a refresh is refused, but PostgREST still answers the old access token, for up to an hour (`jwt_expiry`). The app shows "You've been signed out" only at its next refresh. That is Supabase's design, but step 7 has to wait for it.
- **The bundle ID is still `com.example.rounds`** (iOS and Android). TestFlight and Play need the real one before step 1.

**Simulator walk, Nov 29** (iPhone 17, against the local stack, with a local-only reviewer account):
- **Walked:**
  - Welcome;
  - Sign in with an address that has no ending, then a real send;
  - Check your email: waiting, wrong code, then the right code, moving on to Your profile;
  - closing and reopening, still signed in;
  - Log in and the reviewer's password path, wrong then right;
  - Welcome, Log in and the password step at the largest text.
- **Found four bugs, all fixed with tests that failed before:**
  - the status bar stayed light after Welcome. There's now a dark-icon default for the app, which Welcome's plum ground overrides (`lib/core/theme/system_bars.dart`);
  - the address broke at a dot when it would fit whole on the next line (`note_address.dart`);
  - typing fast after a wrong code lost digits, showed the old code again and sent extra checks (`code_formatter.dart`, `app_code_entry.dart`);
  - at the largest text, an error under a field appeared off-screen. Errors now scroll into view in every form (`error_reveal.dart`).
- **A fifth fault, found by the new tests:** `KeptSwitcher` crashed when a child came back mid-fade.
- **Rechecked on the simulator after the fixes:** a dark status bar, the address whole on its own line, and a fast burst after a wrong code signing in, with exactly two checks sent.
- **Not walked on the simulator:**
  - "You've been signed out", which needs a token refresh, up to an hour (the local-stack test covers it);
  - Open mail app;
  - Reduce Motion.

### Steps on real phones

**Before the phones** (each live change on Caleb's word, decision 13):
- On live, in this order: push Sprint 3's and this sprint's migrations (`supabase db push --remote --dry-run`, then without `--dry-run`). Then:
  - turn sign-ups on;
  - set the sender's SMTP settings;
  - set the code timing: 6 digits, 600 seconds, 60 seconds between sends;
  - paste the code-only templates from `supabase/templates/` into both Magic Link and Confirm signup.
- Make Apple's reviewer an account on live with a password, and its address confirmed (Authentication, Add user). Build with that address as `REVIEWER_EMAIL`.
- Set the real bundle ID, then upload the release build to TestFlight (and to Play's internal track if anyone is on Android). Steps 1 to 11 use that build, not `flutter run`.
- You need two spare addresses of your own, outside the Supabase team, on two providers: say Gmail (address 1) and iCloud or Outlook (address 2). Don't use a friend's.
- Phone A is the iPhone and Phone B the second phone, Android if you have one.
- The friends' build has no Sign out until Sprint 11 (decision 18). To sign a phone out, delete the app and install it again.

**In this order:**

1. **Install.** Install the build on both phones from TestFlight (or Play). Open it on Phone A. It opens on Welcome: the wordmark, "Plans, birthdays and who owes who, for your whole crew in one place.", Continue with email and Log in. There is no Continue with Apple and no Terms line.
2. **A code from the live sender (Phone A, address 1).**
   1. Tap Continue with email. "What's your email?" shows. Type address 1 with a capital letter and a space at the end. Tap Send code and note the time.
   2. "Check your email" names the address in lower case, without the space. Under the boxes: "Nothing yet? Check your spam folder. You can ask for a new one in 0:59", counting down.
   3. **Open mail app:** tap it. On iPhone, Mail opens at the inbox. Come back to the app: Check your email is as you left it, still counting down.
   4. On another device, open address 1's inbox. The email lands **within a minute** of the time you noted, in the inbox, not spam. It is from your sender's address on your domain, with the subject "Your Rounds code". It holds one 6-digit code, says it works for 10 minutes, and has no link and no button. Note when it landed, and where.
   5. Type the code. At the sixth digit the boxes turn mint one after another, "That's the one. Signing you in." shows, and Your profile opens.
3. **The new-person setup (Phone A).** On Your profile ("What should friends call you?"), type a first name and a birthday and tap Continue. "Last step: find your crew" shows. Start a new group called "Phone check" (it is removed in step 11). Home opens with the tab bar. On Crew, tap Invite and note the code.
4. **Wrong, too soon, too many and expired (Phone B, address 2).** Steps 4.2 and 4.3 must each be done within a minute of the send before them.
   1. Tap Continue with email, type address 2, tap Send code, and note the time. Check your email shows, counting down from 0:59. There is no Send a new code yet. Tap **Open mail app:** on Android, the phone's chosen email app opens. With none set up, a toast says "Couldn't open a mail app. Open your email from the home screen." (If Phone B is an iPhone, Mail opens, as on Phone A.) Come back: Check your email is as you left it.
   2. **Too many tries:** within the minute, close the app (swipe it away) and open it again. It opens on Welcome, because the code wasn't used. Tap Continue with email, type address 2 and tap Send code. The screen says "Too many tries. Wait a couple of minutes, then ask for a new code." The field's ring stays as it was, and the button counts down "Try again in 2:00" and can't be tapped. When it reaches the end, Send code comes back. Tap it: Check your email opens, and a second email lands.
   3. **Resend too soon:** within a minute, tap Use a different email, leave the address as it is, and tap Send code. It goes straight back to Check your email, counting down what's left of the same minute. No third email lands.
   4. **Wrong code:** type six digits that aren't the code. The boxes shake once and ring red, and "That code didn't match. Check the email and try again." shows. Send a new code takes Open mail app's place, counting down if the minute isn't up. Type one more digit: the boxes clear and start again from that digit.
   5. **Expired:** wait 10 minutes from the second send, by the clock. Then type the second email's code. The heading becomes "That code has expired", with "Codes only last a short while. We can send a fresh one to" your address. The boxes are empty and take no keys. Tap Send a new code. A third email lands, and its code signs you in to Your profile.
   6. **Nothing before the group:** on Your profile, nothing else can be reached, no tab bar, no Home, Events or Crew. On Join or start, the same. That is the new account reading nothing (gap X1) as a phone sees it. Fill in Your profile, then join with Phone A's code from step 3. Home opens. On Crew both people show, and on Phone A pull down on Crew: both show there too.
5. **Log in on a second phone (Phone B, address 1).** Delete the app on Phone B and install it again. Tap Log in. "Welcome back" shows. Type address 1 and send. The code lands within a minute. Type it: Home opens at once, with "Phone check" and no Your profile. Phone A is still signed in as address 1, so both phones now are.
6. **Closing and reopening (Phone A).**
   1. Swipe the app away and open it again. It opens on Home, signed in, with no Welcome.
   2. Turn the phone off and on, and open the app again: Home.
   3. Leave it for more than an hour, so the access token runs out, and open it again: still Home, with no sign-in.
7. **Signed out by the server (Phone A).**
   1. In the dashboard's SQL editor, revoke address 1's sessions. This signs out both phones:
      ```sql
      delete from auth.sessions
       where user_id = (select id from auth.users where email = '<address 1>');
      ```
   2. The app goes on showing Home until its next refresh: up to an hour, as found above. Leave it open, or close it and open it after the hour. "You've been signed out" shows: "Rounds couldn't keep you signed in on this phone. Your plans and balances are safe."
   3. Tap Sign in again. Welcome opens, not the code screen. Log in with address 1 and its code: Home, with the group.
8. **Apple's reviewer (Phone B, after deleting and installing again).**
    1. Tap Continue with email and type the reviewer's address. Send code gives way to a hidden password field and Sign in.
    2. Type a wrong password: "That password isn't right. Check it and try again." under the field.
    3. Type the right one: Your profile opens. No email went to the reviewer's inbox. Fill it in, and Join or start shows with no group: the reviewer never sees "Phone check".
    4. Change the address to anyone else's. Send code comes back in place of the password.
9. **The largest text, and Reduce Motion (the smaller phone).**
    1. Set the largest text size:
       - iPhone: Settings, Accessibility, Display & Text Size, Larger Text, the slider at the end;
       - Android: the largest Font size and Display size.
    2. Look at each of these:
       - Welcome;
       - Sign in empty, and with "name@example" ("That email is missing its ending, like .com.");
       - Too many tries, and Log in;
       - the reviewer's password step;
       - Check your email waiting, with a wrong code, and expired;
       - "You've been signed out".
       Look for cut-off words, "…" and overlaps, and check every button can be reached and tapped.
    3. Turn on Reduce Motion (Android: Remove animations). Type a code: the digits only fade in. A wrong code doesn't shake; its rings and line crossfade. A right code turns all six mint at once. The screens crossfade, with nothing sliding.
10. **No "Sign in as" in the TestFlight build.** On a fresh install, Welcome has no "Sign in as a test person" under Log in. Signed in, there is no initial in the top bar to sign out from, and nothing in the app names Sam, Jordan, Alex, Riley, Casey, Morgan or Taylor.
11. **No test people on live, and the phone check removed** (dashboard SQL editor, on Caleb's word, decision 13).
    1. **Look first.** This reads only:
       ```sql
       -- 1. The test people: the seed's seven ids, and any @example.test address.
       select u.id, u.email, u.created_at, u.last_sign_in_at
         from auth.users u
        where u.id::text like '00000000-0000-4000-8000-00000000000_'
           or u.email ilike '%@example.test'
        order by u.email;

       -- 2. Groups a test person owns, and how many in each are NOT test people.
       select g.id, g.name, count(m.user_id) as members,
              count(m.user_id) filter (
                where m.user_id::text not like '00000000-0000-4000-8000-00000000000_'
                  and m.user_id not in (select id from auth.users where email ilike '%@example.test')
              ) as real_members
         from public.groups g
         left join public.memberships m on m.group_id = g.id
        where g.owner_id::text like '00000000-0000-4000-8000-00000000000_'
           or g.owner_id in (select id from auth.users where email ilike '%@example.test')
        group by g.id, g.name
        order by g.name;

       -- 3. Events a test person made in a group a test person doesn't own.
       select e.id, e.title, g.name as group_name
         from public.events e
         join public.groups g on g.id = e.group_id
        where (e.creator_id::text like '00000000-0000-4000-8000-00000000000_'
               or e.creator_id in (select id from auth.users where email ilike '%@example.test'))
          and not (g.owner_id::text like '00000000-0000-4000-8000-00000000000_'
                   or g.owner_id in (select id from auth.users where email ilike '%@example.test'));
       ```
       Stop and ask before removing anything if any of these is true:
       - 1 lists an address that isn't one of the seven;
       - 2 shows `real_members` above 0;
       - 3 returns a row.
    2. **Remove, their groups first.** An owner can't be deleted while they own a group, and an event's maker can't be deleted while the event is there. Run it all at once; it commits only if every statement works:
       ```sql
       begin;
       create temporary table test_people on commit drop as
         select id from auth.users
          where id::text like '00000000-0000-4000-8000-00000000000_'
             or email ilike '%@example.test';
       -- a. Events they made (query 3 said none sit in a group they don't own).
       delete from public.events e using test_people t where e.creator_id = t.id;
       -- b. Their groups, with the groups' members, invites, events, RSVPs and Secret Santa.
       delete from public.groups g using test_people t where g.owner_id = t.id;
       -- c. Then the test people, with their profiles and sign-ins.
       delete from auth.users u using test_people t where u.id = t.id;
       -- d. Every count must be 0.
       select (select count(*) from auth.users u join test_people t on t.id = u.id) as accounts,
              (select count(*) from public.profiles p join test_people t on t.id = p.id) as profiles,
              (select count(*) from public.groups g join test_people t on t.id = g.owner_id) as groups;
       commit;
       ```
       Run on the local stack in a transaction that was rolled back, with The Usuals and a drawn swap in the way: it removed 19 accounts, their group, its events and swap, and left 0 of each. Run query 1 again on live: no rows.
    3. **The phone check.** Remove "Phone check" and the two spare accounts the same way. In 11.2, put this in place of the `create temporary table` statement:
       ```sql
       create temporary table test_people on commit drop as
         select id from auth.users where email in ('<address 1>', '<address 2>');
       ```
       Keep the reviewer's account.

## Waiting on Caleb

- **New words with no board** (in `lib/l10n/app_en.arb`, each marked "Sprint 13: link" where the link brings back the board's):
  - "Send code";
  - "We'll send a 6-digit code to sign you in. No password to remember.";
  - "Enter the email you signed up with and we'll send a code.";
  - "We sent a 6-digit code to {email}. Type it below.";
  - "Codes only last a short while. We can send a fresh one to {email}.";
  - "Too many tries. Wait a couple of minutes, then ask for a new code.";
  - the password step's words;
  - the failures;
  - "Sign in as a test person";
  - Join's "Too many wrong codes. Try again in an hour.".
  The email itself ("Your Rounds code") has no board either.
- **Sign in again:** Welcome (as built) or Log in (as the board links)? Decision 23.
- **The spec row** for `invite_code_attempts` (decision 19).
- **The errands:**
  - Apple enrolment;
  - the domain and sender;
  - who's on Android;
  - the bundle ID.
- **Live, in the order "Before the phones" gives,** each on his word.

## Where work resumes

On `sprint-4/sign-in`, in its pull request:

1. Caleb adds the spec row, approves the words, and picks where Sign in again goes.
2. Set the bundle ID, then make the live changes in "Before the phones".
3. Upload to TestFlight (and Play if needed), run "Steps on real phones", and mark the sprint done if they pass.

## Where the next sprint picks up

The fix days, Dec 15 to 17, once Caleb marks Sprint 4 done: friends install, sign in and join; one throwaway run of the whole swap on spare addresses; then the last build by Thursday evening. After December, Sprint 5 · Events, finished.
