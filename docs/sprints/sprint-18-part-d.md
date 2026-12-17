# Sprint 18 · Part D · The app: claiming web answers, Android's link, profiles with no birthday

Built Dec 16, 2026 on `sprint-18/app-claim`, pull request [118](https://github.com/CalebTB/Rounds/pull/118) into `dev`. From `docs/sprints/sprint-18-plan.md`, Part D.

The close folds this note into `docs/sprints/sprint-18.md`. Keep it short and factual.

## What was built

The branch's first commit is the amended plan (Builds 14, Done when 9, approved Dec 13), unchanged, and the spec's
`profiles` row with `birth_month?` and `birth_day?`, as Caleb's edit (his yes on this part's card, Dec 16).

- **Line 10, automatically after every sign-in.** `WebAnswersClaim` (`lib/features/one_offs/claim/`) calls
  `claim_web_answers()` once for each sign-in, and once each time the app starts signed in. It waits until the person
  is past Your profile (the server needs the profile, RD002) and runs while they land, so it never holds up sign-in. A
  failure is silent and runs again next time. What came over is read again into the group selector, and the tabs' toast
  says "Your answer from the web came over." or "2 answers from the web came over." Someone with no group and no
  one-off yet goes inside the first one-off that came over instead of Join or start a group. The route gate keeps the
  claim listening; the toast sits in the tabs' frame (`WebAnswersToast`).
- **Line 10, "Answered an invite on the web?"** A row on Your profile (V2You, MvpYou), between Your groups and
  Settings. It pushes an email step and a code step with no tab bar: Sign in's email and Check your email screens
  (MvpEmail, MvpCode) with their own words, as the plan's Decided (Dec 12) says. Send code calls the `guest`
  function's `account_code`; the six boxes call `claim_web_answers_with_code`. Back on Your profile a toast says how
  many came over, or "No answers from the web use that email."
- **Line 11.** The Android manifest opens `https://roundsapp.net/e/<code>` in the app, as iPhone's associated domains
  already do. `.env.android.json` isn't in the repo: Caleb adds `WEB_BASE` to his copy (Phone steps, step 1).
- **Line 14.** A profile with no birthday is read without failing, and the app asks for it:
  - `hasProfile` counts a profile only with its birthday, so a web-made account is sent to Your profile, the step
    already built, before it lands. Your profile has no skip. Saving it fills in the same row.
  - The setup gate still finds that person's one-off while they have no whole profile, so once Your profile is saved
    they land inside it, not on Join or start a group.
  - Crew reads a missing birthday as none (`CrewMember.hasBirthday`). That person is in no birthday list or tile
    (`upcomingBirthdays`, which Home, Events and Crew's strip all use), their Crew and Manage group rows have no
    birthday line, and their profile has no birthday card. Your profile and Edit profile read a missing birthday too.

## What was left out, and why

- Your profile doesn't fill in the name a web-made account already has: it would need a new read before the step. The
  person types their name again with their birthday. Say if it should be filled in.
- No new boards or goldens for the two new steps: they have no board (the plan, Decided Dec 12).

## Schema changes

None. Part A's two migrations carry everything this part calls.

## Decisions made along the way

- **D1.** The automatic claim also runs when the app starts with someone already signed in, not only at a fresh
  sign-in, once each launch. It costs one call and catches answers proven on the web after the account was made.
  Default, waiting on Caleb.
- **D2.** It runs from the route gate (kept listening there), with its toast in the tabs' frame, rather than inside
  `setup_redirect.dart`: the redirect stays a pure function of where the person stands. Default, waiting on Caleb.
- **D3.** With no group and no one-off, the first one-off that came over is opened, so Done when 5's friend lands in
  it. While an invite or a guest link of theirs is waiting, the claim waits for the tabs, so those go first. Default,
  waiting on Caleb.
- **D4.** "Answered an invite on the web?" sits on Your profile between Your groups and Settings, with the link icon
  and the line "Bring it over with the email you used". It shows for everyone. Default, waiting on Caleb.
- **D5.** The code step offers Send a new code at once (no one-minute wait as sign-in has): the server allows 3 codes
  an hour to one email and says so when it's over. A wrong, expired or used code reads the same, "That code didn't
  match, or it has run out." (Part A's A5). Default, waiting on Caleb.
- **D6.** The new words are drafts (their descriptions say "wording not yet approved"). Default, waiting on Caleb.
- **D7.** A member with no birthday is held as month and day 0, the value `CrewMember.onEvent` already uses, with
  `hasBirthday` to read it. Your own profile's month and day are nullable. Default, waiting on Caleb.
- **D8.** The manifest's new rule is `pathPrefix="/e/"`, with its slash, so the website's own `/events` pages (Part
  B) stay in the browser. Default, waiting on Caleb.

## Names added or changed

None in `docs/names.json`: no table or server function is added. New routes `/web-answers` and `/web-answers/code`.

## For the other parts

- **Files outside the plan's list for Part D.** `android/app/src/main/AndroidManifest.xml` (line 11, D8),
  `lib/core/navigation/app_shell.dart` (the toast), `app_router.dart` and `app_routes.dart` (the two steps),
  `lib/core/setup/setup_gate.dart` (finding the one-off before the profile is whole), and `lib/features/member/`
  and `lib/features/manage/manage_member_row.dart` (no birthday card or line). No other part touches these.
- **Goldens changed:** `MvpYou`, `DarkYou`, `V2You`, `DarkV2You`, for the new row. They are listed under "Look
  changes" in the pull request.
- **The close.** Done when 5 and 6 need staging with Part A's functions deployed and `RESEND_API_KEY` set (Part A's
  note). Line 6 also needs Hide My Email on a real iPhone.

## Known bugs and rough edges

- The automatic claim's toast and "Answered an invite on the web?" have no board; how they look follows the design
  system's toast and the sign-in screens.

## Done-when checks

- **6. The friend signed in with Apple and Hide My Email uses "Answered an invite on the web?" with the page's email,
  and gets the one-off and their answer.** Passed with the fake repository (`web_answers_test.dart`: the code goes to
  the page's email, the right code brings the one-off into the selector, the toast says how many; wrong code, new code,
  none found, a bad address, too many codes and no connection each tested). The real path is a phone step.
- **7. An Android build's shared link is `roundsapp.net/e/<CODE>`.** Not run here: it needs `WEB_BASE` in
  `.env.android.json` on Caleb's Mac (`EventLinks.build` already writes the domain's link once `WEB_BASE` is set, as
  on iPhone). Phone step.
- **9. A web-made account signs in, is asked for their birthday on the step already built, and lands with their
  one-off in the selector; before that, friends' birthday lists and Crew don't show them.** Passed:
  `web_made_profile_test.dart` walks it on the real screens, and `crew_birthdays_test.dart` and
  `next_birthday_test.dart` show a friend with no birthday in no tile or list, with no birthday line and no birthday
  card. The repository tests read a missing birthday (`supabase_profile_repository_test.dart`,
  `supabase_crew_repository_test.dart`).
- Line 10's automatic claim (the app's half of Done when 5): passed with the fake repository (`web_answers_test.dart`:
  claimed while landing without holding it up, the toast, a silent failure that runs once, and someone with no group
  landing inside it).

## Phone steps

On staging, with Parts A to C merged and the `guest` function deployed with its Resend key.

1. On the Mac, add `"WEB_BASE": "https://roundsapp.net"` to `.env.android.json`. Build Android with it, open a one-off
   you host, tap Copy invite link, and paste it: it reads `https://roundsapp.net/e/<CODE>`. Tap it in Messages on the
   Android phone: Rounds opens on the event.
2. On a laptop, make an event on the website with a new email and a name only. On the iPhone, sign in to Rounds with
   that email: Your profile opens, with no skip. Fill in your name and birthday and tap Continue: you land inside the
   event, with it in the selector.
3. Answer that event's link on a phone browser as a guest, keep it for the app with a second email, then sign in to the
   app with Apple using Hide My Email. On Your profile tap "Answered an invite on the web?", type the second email,
   tap Send code, and type the code from the email: back on Your profile a toast says your answer came over, and the
   event is in the selector with your answer.
4. Sign out and sign in again with an account whose email has a web answer kept: the toast "Your answer from the web
   came over." shows once you land.

## Checks

- `python3 scripts/check_all.py`: clean.
- `flutter analyze`: no issues.
- Tests: the new and changed tests, then `test/core`, `test/done_when`, and the one-offs, Home, Join, Invite, groups, You,
  profile, sign-in, member, Manage, Crew and Your groups tests with the app and phone-size tests: 2,793 passed, 10
  skipped, none failed. The board shots: 376 passed, after `MvpYou`, `DarkYou`, `V2You` and `DarkV2You` were made again.
  CI runs the full suite on the pull request.
- Database tests: not run, no migration in this part.
