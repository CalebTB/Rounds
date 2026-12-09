# Hand-off

The one file a new chat reads first. `/handoff` rewrites it at the end of every sprint.

## Where things stand

- **Sprint 17 · One-off events and guests is built** (Dec 9). Its note is `docs/sprints/sprint-17.md`, its phone steps `docs/sprints/sprint-17-phone-steps.md`. One branch, `claude/project-thread-g2yye5`, with a pull request into `dev`. It has:
  - two migrations, `20261209150829_one_off_events_and_guests.sql` and `20261209161226_one_off_reads.sql`: `event_guests`, `event_links`, one-offs (`events.group_id` optional), the one event-level access check read once per query (review P-04), money scoped to one event, and the guest's web functions with per-address limits;
  - the `guest` Edge Function and the guest page at `web/e/` (Turnstile on answers, a private guest token in the browser);
  - Who's it for, one-offs in the selector with Event, Guests, Money and Settings tabs, the host's link and removing a guest, a group event with guests, Over and Make it a round (Motion 28), and You're in from `rounds://e/<CODE>?g=<token>`;
  - the access audit's two must-fixes and the design check's should-fixes, fixed;
  - the spec's data model with the new tables (Caleb's edit, Dec 9).
  - Caleb's calls on Dec 9: guests are known by a private token, not anonymous sign-in; the tables are `event_guests` and `event_links`; no cost share on the guest page before Sprint 21; the guest pages go live with v2.
- **Sprint 16.7 · Clean-up** was merged into `dev` (PR 64, Dec 9). It waits on Caleb's phone steps (`docs/sprints/sprint-16.7-phone-steps.md`) and his answer on the contacts line.
- **The plan changed on Dec 7 (Caleb): version 1.5.0 is the first build friends get.**
  - **What it carries:** version 1, Sprint 16's groups, circles (pulled forward from Sprint 24, without carpools), and the Secret Santa question.
  - **The sprints that make it:** 16.5 · Circles and 16.6 · Ready for 1.5. After that, v2 carries on from Sprint 17 in its old order, and Sprint 24 keeps only carpools.
  - **Where the entries are:** both are in `docs/sprints/v1.5-entries-draft.md`, which also covers the release steps. They aren't in the Sprint Plan on claude.ai yet (see "For the source docs").
- **Sprint 16.6 · Ready for 1.5 is built** (Dec 8). It has two branches cut from `dev`, each with a pull request into `dev`:
  - **`sprint-16.6/ready-for-1.5`:**
    - the Secret Santa question under the RSVP after any answer, the Secret Santa card above Who's coming once you're in, and the Secret Santa screen without "Are you in?" (Caleb's Dec 8 change, decisions 8 to 11);
    - a shorter Who's coming, whose whole card opens the guest list;
    - Home after 30 minutes away (`AppConfig.homeAfter`, `LongAway`);
    - picked, I'm in green and Not this year red;
    - the Crew tab's compact birthday tiles, from PR 53's boards (decision 17);
    - the group selector with one group too, so Start or join a group is always in reach (decision 18);
    - the bring list as rows with a small Claim and Undo, a claim that rises and pops, and Add pinned at the bottom above the tabs with new things growing in under the rest (Caleb's asks while walking it, decisions 12 to 16);
    - the sprint note and phone steps. This branch is PR 51.
  - **`sprint-16.6/release-1.5.0`:** the release prep. It has `1.5.0+1`, the 1.5.0 release notes, 1.0.0 folded in, and `docs/RELEASES.md`'s first release. `scripts/release.py check` says "Ready to release v1.5.0 (build 1)."
  - **Done in the sprint:** the dark pass against the boards found no differences, and the contrast test already covers the new tints. The push icon has a likely cause: an old `com.example.rounds` app still on the iPhone.
  - **The note:** `docs/sprints/sprint-16.6.md`, with decisions 1 to 18. The phone steps are in `docs/sprints/sprint-16.6-phone-steps.md`; step 7 is the bring list.
  - **No migration.**
  - **Checks:**
    - every check passed: `check_all`, `flutter analyze`, 5,401 Flutter tests and 3,280 database tests, before the bring list changes;
    - after them and decision 18 (Dec 9): the full suite, 5,412 passed and 25 skipped;
    - `/design-check`'s two must-fixes were fixed;
    - seen on the simulator as Sam, in light and dark (Dec 8), and the Dec 8 changes as Jordan in light. Not yet run on a phone.
- **Sprint 16.5 · Circles** was merged into `dev` (PR 50, Dec 8). It is waiting on Caleb's phone steps (`docs/sprints/sprint-16.5-phone-steps.md`), then his "done" and the tag. Its decisions 7 and 9 stay as built, and its rough edges wait (Caleb, Dec 8).
- **Sprint 16 · Multiple groups** was merged into `dev` (PR 46, Dec 8). It is waiting on Caleb's phone steps (`docs/sprints/sprint-16-phone-steps.md`), then his "done" and the `sprint-16` tag. Its note is `docs/sprints/sprint-16.md`.
- **Environments** (PR 45, Dec 7; `docs/RELEASES.md`):
  - **Staging:** `staging-dev` (`mzmephyzwvhkipmqjeql`) follows `dev`. A merge into `dev` applies its migrations and functions there.
  - **Live:** production (`jyjgugcyfsbuqwtfzuqo`) changes only with a release merged into `main`. Never `supabase db push` to either.
  - **Tags:** made by GitHub workflows only.
- **Version 1 (Sprints 0 to 15)** is on `main` (PRs 33 to 38). It never ships alone: it goes out inside 1.5.0 (Caleb, Dec 7). Sprints 6 to 15 still wait on their phone steps. Marking each done is Caleb's.
- **The domain is `roundsapp.net`** (Cloudflare). Cloudflare Pages serves `web/` from `main`.
  - **Sign-in email** goes through Resend on `mail.roundsapp.net`.
  - **Android is on hold** until after v2 (Caleb, Dec 6).
  - **Pushes work** on Caleb's iPhone.
  - **CAPTCHA** (Turnstile) has been on live since Dec 6.
- **CI** (GitHub Actions) is running again. Subagents run only the tests for what they touch, and the full suite runs on the pull request.
- **The boards moved to four tabs** (PR 53, merged into `dev` Dec 8, and into this branch): every v2 board, its dark twin and the motions with a tab bar show Home, Events, Crew and Money, with the profile circle in the top bar. The Crew tab's birthdays are now compact tiles in version 1 and v2; Caleb asked for them in 1.5, and they are built on PR 51 (Sprint 16.6's decision 17).
- **Last sprint note:** `docs/sprints/sprint-17.md`. The one before is `docs/sprints/sprint-16.7.md`.

## Next three tasks

1. **Sprint 17's pull request and phone steps** (Caleb): review and merge it into `dev`, then `docs/sprints/sprint-17-phone-steps.md`, with 16.6's and 16.7's (`docs/sprints/sprint-16.7-phone-steps.md`, `docs/sprints/sprint-16.6-phone-steps.md`). The guest page needs the `guest` function served locally (`web/README.md`). Before v2 ships, the live Turnstile site key goes in `web/e/index.html` and `TURNSTILE_SECRET_KEY` in the function's secrets.
2. **Release 1.5.0 to TestFlight, then to App Review** (Caleb, Dec 9: friends test it on TestFlight, then the official build is resubmitted). In this order:
   1. Done, Dec 9: `/ship-check` and `/rls-audit` on `dev`.
   2. Done, Dec 9: "Release v1.5.0" (PR 61) from `dev` into `main`, merged with a merge commit. GitHub tagged `v1.5.0` on `127a554`; Supabase's check passed, and live lists all 19 migrations through `circles`.
   3. Not needed: live has no test people. A read-only check on Dec 9 found 7 accounts, none with the seed's ids or an `@example.test` email, and no profile with the seed's ids; they were removed before. `scripts/review/remove_test_people.sql` stays for any project that has them.
   4. Built from the tag on Dec 9 (`docs/release/app-store-submission.md`, section 2): 1.5.0 (1), `com.calebbyers.rounds`, Apple Distribution. Caleb uploads it with Transporter or Xcode's Organizer, then tests it on his iPhone from TestFlight (internal).
   5. Add build 1.5.0 (1) to the external TestFlight group "Friends", which already has five friends on 1.0.0 (1) through a public link. The first build of a new version there goes through Beta App Review, usually within a day.
   6. Done, Dec 9 (Caleb's go): the 1.0.0 submission was taken out of review with Cancel Submission (App Store Connect's name for Remove from Review now), the version changed to 1.5.0, build 1.0.0 (1) swapped for 1.5.0 (1), and saved. Release stays "Manually release this version", so an approval publishes nothing until Caleb presses Release; friends test on TestFlight meanwhile, and a bug they find means build 1.5.0 (2) and a resubmit.
   7. Submitted, Dec 9 (Caleb): iOS 1.5.0 to App Review and build 1.5.0 (1) to TestFlight's Beta App Review for the Friends group, both "Waiting for Review". The App Review notes were rewritten for 1.5 (groups, circles, Mute this group; "one group per account" gone). There is no "What's New" on a first version.
   8. Next: when TestFlight's review passes, friends get 1.5.0 (1) through the same public link. When App Review approves, Caleb presses Release (the version is set to release manually). A bug friends find before then means build 1.5.0 (2) and a resubmit.
   - Staging (`send-push`'s secrets on `staging-dev`, a private test-people password, `.env.staging.json`) is still wanted for later sprints' phone steps, but 1.5.0 doesn't wait on it.
3. **Sprint 18 · The website: make an event from roundsapp.net.** It builds on the guest page and the `guest` function from Sprint 17.

   **Held for later:** Android.

## Open questions

From Sprint 17 (each is in `docs/sprints/sprint-17.md`):

- **The More button on a one-off's Event tab** (decision 14): `V2OneOffInside` shows only the bell, but without More the host can't edit, cancel or add a cost. Keep it?
- **A link with no token opens the event in the app only for its host** (decision 13). A member who taps it gets the web page in the in-app browser. Worth a server function so members land on the event?
- **The Turnstile site key and secret** for the guest page and the `guest` function, before v2 ships.
- **Rough edges:** a one-off can't start as a date poll (`create_poll` is group-only), and the bell's money rows stay group-scoped. Which sprint?

From Sprint 16.7 (each is in `docs/sprints/sprint-16.7.md`):

- **`NSContactsUsageDescription` stays** (decision 1): iPhone's add-to-calendar screen may reach Contacts for places, and iOS closes an app that does so without the line. Fine?
- **The Sprint Plan on claude.ai** needs the 16.7 entry, from `docs/sprints/sprint-16.7-entry-draft.md`.

From Sprint 16.6 (each is in `docs/sprints/sprint-16.6.md`):

Caleb took the defaults on decisions 1 to 7 (Dec 8). Still open:

- **`AppChip` overflows by about 3 pt** at the largest text on the smallest phone. It shows on the Secret Santa card's "Not this year" chip, which only a host who said Not this year now sees. Fix the shared chip, which touches every chip, in a later sprint?
- **The push icon:** is there a second "Rounds" app with Flutter's logo on your iPhone? Phone step 5 deletes it. Every icon in the repo and in the built app is the Rounds mark (checked again Dec 8), so the cause is on the phone.
- **What's new in the 1.5.0 release notes** (on `sprint-16.6/release-1.5.0`): your words before it goes into App Store Connect?
- **The open poll "Cabin weekend"** shows under This week on Events, with no day ("JAN ?"), as Sprint 7 built it. Worth changing later?

From Sprint 16.5 (each is in `docs/sprints/sprint-16.5.md`):

- **The rough edges** wait, Caleb said on Dec 8. They are:
  - a new migration to clear the 4 lint warnings;
  - the 40-character cap on the circle name field;
  - "Do it again" keeping the circle.

  Which sprint?
- **The Sprint Plan on claude.ai** needs the 16.5 and 16.6 entries. Until then, both are built from the draft.

From Sprint 16 (each is in `docs/sprints/sprint-16.md`):

- **A one-off's settings** (Mute, Leave) for Sprint 17, now that there is no Settings tab. Manage-group style, from the one-off's own screen?
- **Two people sharing an avatar colour** within a group is possible with fifteen colours picked from the account id. Is that fine, or should a group nudge clashes apart?
- **The selected group's profile row and Your groups** share the crew icon. Keep, or give Your groups its own?
- **`cases_test.sql` in CI:** add a step that resets, loads the cases and runs it?
- **`/prune`:** the RD003 paths, `CrewRepository.myGroupId`, and the v1 money and poll functions once only v2 calls them.
- **The phone steps say "local stack only".** Staging now has the migrations but not the cases. Seed the cases on staging too?

From Sprint 15 (each is in `docs/sprints/sprint-15.md`):

- **Decisions 4 to 16** were made while building, each to keep or change. The ones most worth a look:
  - 11: no 2-second wait before the offline banner, matching every other screen, where the README asks for one;
  - 13: the banner's saved time drops under "You're offline" when the two don't fit, a change to the shared banner;
  - 5: a store page that won't open shows a toast with Retry;
  - 8: the banner shows over live plans too while offline.
- **Reports:** who reads them and how fast (`docs/release/reports.md` proposes Caleb, within 24 hours, with a daily look). Build an email nudge for a new report in a later sprint?
- **`NSContactsUsageDescription`** is still in `Info.plist` with no feature behind it (Sprint 5's question). Remove it before review?
- **`ITSAppUsesNonExemptEncryption` = `NO`** in `Info.plist`, so App Store Connect stops asking on every upload. Add it?
- **The board and the OfflineBanner README disagree** on the banner's padding (`space-2` against `space-3`, decision 12). Which wins?
- **Secret Santa from year to year** (asked Dec 6): pairs belong to one event and last year's match isn't remembered. Add pairs that copy over from last year, or a one-way "not the same as last year" rule, in a later sprint?

From Sprint 14.5 (each is in `docs/sprints/sprint-14.5.md`):

- **Decisions 5 to 21** were made while building, each to keep or change. Caleb said yes to 22, the feed redirect, on Dec 6. The ones most worth a look:
  - 5: one open report covers reports of a person only, not of messages;
  - 6 and 7: what isn't counted (a device re-registering, polls, the repeats job, retries);
  - 8: `join_group` with no address header skips the count per address;
  - 12: the Turnstile page at `WEB_BASE`, so the widget lists `roundsapp.net` and not `localhost`;
  - 15: with more than 100 unread, the New line sits at the top of the first page;
  - 19: Android's `allowBackup` is off, which also stops backing up the theme choice;
  - 21: the plan test now checks that an index is used, not which one.
- **The access audit's two nits:** revoke `service_role`'s rights on `rate_counts`, and its execute on `check_rate_on_insert` and `photo_folder_has_room`, in a later migration, or leave them?
- **A delete inside an older chat page** already loaded shows only after the chat is reopened. Fine for now?
- **The longer invite code.** The review asked for 8 characters instead of 6. It waits for the Join board to be redrawn with 8 boxes; Invite to group and the invite page show the code too. Since this sprint, wrong codes are limited per address as well as per account (10 an hour each), so it's less urgent. Redraw the boards, then build it in Sprint 15 or later?
- **Passwords:** on live only Apple's reviewer account has one; the test people have one on the local stack only. Friends use the email link or code, or Apple. The Auth settings (minimum length 8, leaked-password protection) guard only those accounts. Live has no test people (checked Dec 9).

From Sprint 14 (each is in `docs/sprints/sprint-14.md`):

- **The launch's decisions 17 to 21:** one circle opening for both motions; Home's cascade keeping Motion 23's order (the board's tab bar comes two staggers earlier); the steady spin with no curve token; `easeSettle` for the boards' ease-out; the minute on the app clock.
- **Motion 2's board is retired** (Caleb, Dec 6): it is off the canvas, and its file and its rows in `design/INDEX.md` are gone.

- **Decisions 1 to 8** were made while building, each to keep or change. The ones most worth a look:
  - 2: the switch shows at once, with no cross-fade;
  - 3: the Android navigation bar see-through, its buttons following the theme;
  - 7: `SystemBars.onBg` replaced by `onLight` and `onDark` without asking first.
- **Your profile's Settings row** still says "Notifications, calendar feed, account". Add "appearance"?
- **The text field's cursor and focus ring** are `plum`, as the board draws them. In dark that is about 3.1 to 1 on `surface`, the faintest edge in the app. Keep it, or ask for a brighter ring in dark?
- **`web/terms/` and `web/delete-account/`** have no dark styles. The plan names only the invite page. Add them?
- **"Make a new link" is underlined** where `MvpCrewInvite` draws no underline (from Sprint 13). Keep it?
- **Home's half of Motion 2 and Welcome's buttons rising one by one** stayed out, since Sprint 14 adds no motions. Put them in Sprint 15, or leave them?

From Sprint 13 (each is in `docs/sprints/sprint-13.md`):

- **Decisions 7 to 10 and 17 to 22** were made while building, each to keep or change. The ones most worth a look:
  - 7: Copy invite link in an event menu copies the group's link;
  - 9: the overall cap of 200 wrong lookups an hour can close every preview;
  - 18: Enter a code hidden for someone already in a group;
  - 21: Motion 1 at about 2.9 s against the board's 3.3 s.
- **`invite_preview`'s unused photo paths:** drop them? That means changing the committed migration before it goes to live, or adding a second one.
- **Renames for `/change-name`:** the "new code" names behind Make a new link, `signInSendCode` holding "Send link", and `PendingInviteStore` serving the seen invite too.
- **Two older local-stack failures** (`cold_start` since Sprint 6, `live_answers`), and local-stack files breaking each other when run together. Fix in the next sprint?
- **Home's half of Motion 2 and Welcome's buttons rising one by one:** moved to Sprint 14's questions.

From Sprint 12 (each is in `docs/sprints/sprint-12.md`):

- **Decisions 9 to 33** were made while building, each to keep or change. The ones most worth a look: 28 (your face opens in as a circle, not the board's scale, so the initial never changes size), 21 and 22 (the label as typed in "You're bringing …", and the foot saying "something else" instead of naming an open thing), 17 (the card's bottom padding `space4`, the board's `space3`), 12 (claims freed when someone leaves, the things they added kept) and 15 (the push and bell words, no board).
- **The host board's order** (claimed first, `MvpBringHost` and `MvpEvent`) is treated as a drawing slip (decisions 1 and 16). The boards could be redrawn to match.
- **`/prune` candidate from Sprint 12:** the ×, a copy of `AppLinkTile`'s private badge (decision 19). Make one shared badge?
- **Deno in CI:** `send-push` gained `slot_removed`, and its tests still never run.

From Sprint 11 (each is in `docs/sprints/sprint-11.md`):

- **A group's only member can't delete their account.** `delete_account` refuses any owner, an owner can't leave, and there's nobody to transfer to. Apple wants deletion possible from inside the app. One way: when the owner is the group's only member, deleting the account deletes the group too. Which?
- **Decisions 10 to 37** were made while building, each to keep or change. The ones most worth a look: 25 (Delete account stops before anything is removed if the photo can't be deleted), 33 ("Make a new link" inline, its tap area the words alone), 24 (the owner's sheet words, no board), 11 (what the feed holds: no open polls, the last 90 days, a timed event two hours long).
- **The `web/` drafts** need Caleb's read, the help address and a date before they're hosted.
- **The other ask-first sheets** (member, manage, chat, cancel) could move onto `showAppConfirmSheet` (decision 29), which settles Sprint 9's "one shared ask-first sheet?" for the new ones only.
- **`/prune` candidates from Sprint 11:** removed in Sprint 14.
- **Deno in CI:** `ics` adds 34 tests that never run here or in CI.

Settled by Sprint 11: Sprint 10's "no way to add pay links after Not now" (Edit profile has them), Sprint 6's "Not now is final until Settings" (Turn on asks the phone if it was never asked, decision 9), and Sprint 4's "real accounts can't sign out" (Settings has Sign out).

From Sprint 10 (each is in `docs/sprints/sprint-10.md`):

- **Decisions 11 to 53** were made while building, each to keep or change.
- **The push words** (decision 16) were written by the build: "Jordan paid you back", "You owe Jordan $18. Pay them back when you can." and the new-cost line.
- **The bell's nudge row** drops `MvpInbox`'s "for Cabin weekend": a nudge covers every event between two people. Keep it short, or name the events?
- **Cost and pay-link rows wrap** on Settle up and the pay links card, against the ListRow README's one line and "…" (decision 39). Fine, or cap the note and event line?
- **Home's Balances shows at most three rows** (decision 41). The boards draw two.
- **The pay links sheet asks once per person per phone** (decision 27). Since Sprint 11, Edit profile adds links any time.
- **The Events tab's Past list money line** (`MvpEventsPast`: "You owe $18", "all settled") isn't in the entry, so it isn't built. Add it?
- **The host's More menu scrolls** at the largest text on the smallest phone, with four tiles. Fine?
- **Shared names:** the offline banner's cap reuses `chatNoticesMaxShare`, and someone who left reads `santaSomeoneWhoLeft`. Rename them to general names (`/change-name`)?
- **`/prune` candidates from Sprint 10:** removed in Sprint 14.
- **Deno in CI** matters more again: `send-push` changed twice this sprint and has never run.

From Sprint 9 (each is in `docs/sprints/sprint-9.md`):

- **Motion 9's rising rows on a tab switch:** no tab switch has them, because the TabBar README says "Nothing slides". Which wins?
- **Keeping chats on the phone** (the offline fix): fine as built, with the last 200 messages per chat?
- **Decisions 6 to 28** were made while building, each to keep or change.
- **A muted chat still gets its bell row** (decision 8). Should mute also leave the bell alone?
- **The grey lines' words** (decision 12). Only "moved the time" has a board. The build adds the day ("Sat, Nov 28 at 5 PM") and words the other changes itself.
- **A cancelled event's chat** has no message box and no notice (decision 15). Does it need a board?
- **The push is cut to 200 characters** (decision 7). Is that the right length?
- **Reports have no "remove message" action** in the app (decision 10 and the note's "left out"). Is the dashboard enough?
- **One shared ask-first sheet?** The chat's sheet is the third copy of the shape, after cancel and the member sheets (decision 28).
- **Deno in CI** (Sprint 6's question) is more pressing now: Sprint 9's `send-push` changes have never run.

From Sprint 8 (each is in `docs/sprints/sprint-8.md`):

- **Decisions 6 to 13, 15 to 17 and 20 to 26** were made while building, each to keep or change. Caleb answered 5, 14, 18 and 19 on Dec 1 (the note's "Answered by Caleb").

From Sprint 7 (each is in `docs/sprints/sprint-7.md`):

- **Decisions 6 to 29** were made while building, each to keep or change.
- **The cancel sheet on a poll** says "Everyone who was invited will be told", but only those who voted are told (decision 9). It joins Sprint 6's question on the same sheet, below.
- **`refuse_answer_after_cancel`** now also refuses an answer to a poll. Rename it (`/change-name`)?
- **The bell's coral button** goes to the first waiting row, whatever its kind; `MvpInbox` draws Vote as fill under a coral Reply. Keep "one coral per screen", or Reply coral and Vote always fill?
- **A cancelled poll is in no list** (decision 11): it has no day, so it is neither upcoming nor past, and opens only from the bell. Fine?
- **Votes aren't live** (decision 12). Add `date_poll_votes` to Realtime, as `rsvps` is?

From Sprint 6 (each is in `docs/sprints/sprint-6.md`):

- **Who a cancel tells.** The cancel sheet says "Everyone who was invited will be told" (`MvpEditCancel`), but the server tells only those who replied, as the spec and `MvpEventCancelled` have it (decision 8). Change the sheet's words, or tell everyone?
- **The next event of a repeat** pushes "invited you" every time it is made (decision 7). Too many for a weekly event?
- **Push times are always 12-hour** (decision 12). Should `device_tokens` also record the phone's 24-hour setting?
- **Not now is final** until Settings' banner in Sprint 11 (decision 14). Is that the "ask again later" the build notes mean?
- **The in-app banner's corner** is `radius-md` (the token's "banners") where Motion 9 draws 22, nearer `radius-lg` (decision 18).
- **Deno in CI:** the 59 `send-push` tests never run under Deno. Add a `setup-deno` step to CI?

From Sprint 5 (each is in `docs/sprints/sprint-5.md`):

- **Decisions 12 to 31** were made while building, each to keep or change.
- **The tappable answer chip** against the Chip README (decision 25).
- **`NSContactsUsageDescription`**, which the calendar plugin never uses (decision 30).
- **A cancelled event can't be edited,** so its series can't be ended from it. Is that fine?
- **"I'm in" and wish lists still work on a cancelled event's Secret Santa.** Should they be refused too?

From Sprint 4 (each is in `docs/sprints/sprint-4.md`):

- **The new words** have no board, since the screens and the email say "code" until Sprint 13's link. Are they fine as written? The note's "Waiting on Caleb" lists them.
- **Sign in again** on "You've been signed out" goes to Welcome, but the board links Log in. Which one? (decision 23)
- **A wrong code in the resend minute** shows a disabled "Try again in 0:24" where `MvpCodeWrong` draws a live "Send a new code". Is that right? (decision 20)
- **The guess limit is per account,** and making accounts takes only an email. Is that enough with Supabase's own rate limits? (decision 16)
- **Real accounts can't sign out** in the friends' build until Sprint 11 (decision 18). Is that fine for December?

From Sprint 3 (each is in `docs/sprints/sprint-3.md`):

- **Motion 24's ring** pulses in half-turn beats (`easeGlide`) where the board turns steadily on a linear curve, which has no token. Add a linear token, or keep the beats? (decision 21)
- **The RSVP's tick:** `MvpSantaEvent` draws the event page's RSVP with a tick on the picked answer; `MvpEvent` and `MvpEventMenu` don't. The build follows the two without (decision 24).
- **A friend who leaves after the draw** can no longer read whom they buy for (decision 13). Should they?
- **The draw isn't uniform:** every allowed match comes up, not each equally often. Does that matter?
- **Copy with no board** (decision 27): the errors, "None", "Nobody's in yet", "Someone who left" and the rest. Fine as written?

From Sprint 2 (each is in `docs/sprints/sprint-2.md`):

- **A lapsed session:** settled in Sprint 4. The router shows "You've been signed out" (decisions 6 and 17 there).
- **A problem toast always has Retry.** Edit's "Only the person who made this event can edit it." has one that just reloads. A toast without Retry needs the Toast component and its README to change: worth it?
- **Sprint 1's `.maybeSingle()` reads:** fixed in Sprint 4 (decision 12).

Sprint 1's "Waiting on Caleb" list was settled as decisions 19 to 30 in `docs/sprints/sprint-1.md`. Decisions 28 to 30 also settle three of Sprint 0's questions: the 3.1x size tests, the pinned large titles on Events and Crew, and the waits named in `timing.dart`.

From Sprint 1:

- **The EmptyState README and `MvpCrewSolo` disagree** on the just-you empty state's spacing: `space-8` above and below, against no space above and `space-6` below. The build follows the board. Should the README win?
- **Crew's small Invite draws a 16 pt plus on the boards;** the app uses `icon-sm` (18), so it is 2 pt wider. Should the small button's icon be `icon-sm`, or does it need a token of its own?
- **Six Sprint 1 files were folded into shared components** without asking first (none was ever on `main`). The sprint note lists each one and where its job went. Caleb: fine as is?

Carried from Sprint 0:

- **Picture-size tokens** for the empty-state picture (96) and the error picture (120×80). Until they reach `tokens.json`, both use `avatarLg` (64).
- **The sheet's grabber is 36×4** (the boards draw 36×5, which isn't a token), and its 44 pt close button makes the header 44 tall where the boards draw 36.
- **`/prune` candidates:** settled in Sprint 14. The `.gitkeep` files and the placeholder lines are removed. Every icon is used except the mail icon, which went too. `AppButton.disabledKeepsTone` is used again.

## Decisions not yet in the plan

From Sprint 17 (Caleb, Dec 9, and decisions 3 to 18 in `docs/sprints/sprint-17.md`):

- **A guest on the web is known by a private guest token** kept in the browser; only its hash is stored. The tables are `event_guests` and `event_links`.
- **No cost share on the guest page before Sprint 21,** and the guest pages go live with v2.
- **A claimed guest on a group event** reaches that event alone, under One-offs in their selector. Pay links reach a guest only on a one-off.
- **Web guests can claim from the bring list,** and nobody can answer after an event ends.
- **Settling money works per event** for one-offs and for guests on a group event.
- **Make it a round** moves the one-off into the new group, and its guests get no Do it again.

From the V1.5 re-plan and Sprint 16.5 (Caleb, Dec 7 to 8):

- **1.5.0 is the first release.** 1.0.0 is folded into it, and Sprints 16.5 and 16.6 come before Sprint 17.
- **Circles were pulled forward from Sprint 24,** without carpools.
- **The Secret Santa question moves from Sprint 17 to 16.6.**
- **Circle rules:**
  - Costs on a circle event stay inside the circle.
  - When the creator leaves, the person in the circle longest takes over.
  - The creator can delete a circle, and its events stay with its people.
- **Coming back to the app:** under 30 minutes away, it returns to the same screen. Longer, it opens on Home in the same group with any sheet closed. The 30 minutes lives in the app config.
- **New circle's people are white cards** with a plum edge once picked (Dec 8).
- **The Crew tile has no round mark,** as `V2CircleCrew` draws it.

From Sprint 16.6 (Caleb, Dec 8):

- **Build `1.5.0+1`.** A 1.0.0 submission is waiting for review in App Store Connect (Caleb, Dec 9). It becomes 1.5.0 once friends have tested 1.5.0 on TestFlight; nothing of 1.0.0 reaches people.
- **16.5's decisions 7 and 9 stay as built:** the three undrawn circle states, and circle chat reports going to the group's owner.
- **Coming back after 30 minutes or more** opens Home in the same group, with every tab at its root and sheets closed (`AppConfig.homeAfter`). A push tap or link while away wins.
- **"Join Secret Santa?"** sits inside the RSVP card (`AppChoice.below`) on the event page only. It shows once you've answered the RSVP, whatever the answer, and stays, changeable, until the draw: someone who can't come can still be in the swap.
- **The Secret Santa card** sits above Who's coming, and shows once you're in, or to the host.
- **The Secret Santa screen** is for who's in, the wish list and the reveal; "Are you in?" is answered on the event page only, and a Secret Santa nudge opens the event page.
- **The whole Who's coming card** opens the guest list.
- **Picked, I'm in is green (`mint`) and Not this year red (`danger`).**
- **A bring list claim rises and pops,** and nothing on the list jumps on a claim (Motion 20; decisions 13 and 14).
- **The bring list is rows,** each its own rounded card with a small Claim or Undo at its end; the event page card shows the first four, then "8 more" (decision 15). The old tiles and `AppButton.fillsWidth` were removed through `/prune` (the note's Removed).
- **The bring list's Add is pinned at the bottom, right above the tabs,** from an empty list on; new things grow in under the rest with a mint flash (Motion 15), and Add and the field crossfade both ways (decision 16).
- **The Crew tab's birthdays are compact tiles,** as PR 53's boards draw them: the date and face on one line, the next one on `sunny-tint` (decision 17).
- **The group selector shows with one group too** (decision 18), replacing Sprint 16's "one group: the wordmark, no selector".
- **Shared from 16.6:** `AppChoice.below`, `AppSectionCard.onTap`, `PinnedActionBody.contentTop`, and `Unfold`'s and `HeldUnfold`'s `openAfter`, `foldAfter` and `heightCurve`.

From Sprint 16:

- **No Settings tab** (Caleb, Dec 7). Four tabs and the profile circle stay. Mute is in Manage group, and Your groups is a profile row whose groups open over it without switching. The boards were redrawn on four tabs on Dec 8 (PR 53): the Settings tab board is now Manage group with Mute, and the profile gains Your groups and Settings rows.
- **Birthday notifications** name the oldest group shared with the birthday person, and the push stops only when every shared group is muted (Caleb, Dec 6).
- **One avatar colour per person** in every group, from the account id, out of fifteen (Caleb, Dec 7).
- **Group tiles** are tinted by the group's place among your groups (lavender, sunny, mint, coral) everywhere.
- **Every switch plays Motion 18,** and a switch that lands on a page slides it in after the tab.
- **The v1 functions stay** beside the group-scoped overloads, so the App Store build keeps working when v2's migrations reach live.
- **The test people's cases** load with `scripts/seed_cases.sh`, outside `seed.sql`.

From Sprint 15:

- **The launch gate:** connection, then version, then sign-in; any failure of the version check counts as clear (Caleb, Dec 6). The minimum is read once per start.
- **`APP_STORE_ID`** is a build-time setting (Caleb, Dec 6). Every release build needs it, or Update required's button can't open the App Store on iPhone.
- **Home's saved plans** were built in Sprint 15 for Done-when line 3 (Caleb, Dec 6). Sprint 1's decision 12 ("nothing is saved on the phone") no longer holds.
- **Packages:** `package_info_plus`, to read the installed version.

Carried from bootstrap:

- **Versions:** Flutter is 3.50.1 (Dart 3.14), with Riverpod 3.5, go_router 18 and freezed 4.
- **The Flutter SDK lives at `/Volumes/Coding/Code/flutter`** (Nov 28). The shell's PATH doesn't name it, so run `/Volumes/Coding/Code/flutter/bin/flutter`, or add it to your PATH.
- **Material and Cupertino** come from `material_ui` and `cupertino_ui` (flutter.dev), not `package:flutter/material.dart` or `cupertino.dart`, which Flutter 3.47 deprecated. The localization delegates are listed once, as `appLocalizationsDelegates` in `lib/l10n/app_locale.dart`, which `lib/app.dart` and the tests use. `lib/l10n/generated/` is left out of analysis because gen-l10n still names the old ones.
- **The file line limit** is 1000, not the 400 the plan suggests (`scripts/guard_config.json`).
- **Packages beyond the spec, approved:**
  - `flutter_localizations` and `intl` for the strings file;
  - `json_annotation` and `json_serializable` for models;
  - from Sprint 0, `flutter_svg` for the icons;
  - from Sprint 1, `share_plus` for the phone's share sheet;
  - from Sprint 3, `url_launcher` for opening a wish list's link in the phone's browser.
  - from Sprint 14.5, `flutter_secure_storage` (^11.2.0) for the session, and `cloudflare_turnstile` (^3.8.0, invisible) for the sign-in token. The second brings in `flutter_inappwebview` 6.1.5, whose iOS part comes through CocoaPods (Caleb, Dec 5).
- **The bundle ID** is `com.calebbyers.rounds` on iPhone and Android (Caleb, Dec 2), registered with Apple as an explicit App ID with Push Notifications. It replaced the placeholder `com.example.rounds`; Android's `MainActivity` moved to the new package. Firebase's two apps use it, and so does `FIREBASE_IOS_BUNDLE_ID`. It never changes once the app is in a store.
- **The test people** are Sam, Jordan, Alex, Riley, Casey, Morgan and Taylor, `<first name>@example.test`, with fixed ids ending 001 to 007 (`supabase/seed.sql`).
- **Build-time settings:** the app reads `SUPABASE_URL`, `SUPABASE_PUBLISHABLE_KEY` and, for "Sign in as", `TEST_PEOPLE_PASSWORD` from `--dart-define-from-file=.env.json`, which is git-ignored. From Sprint 14.5, `TURNSTILE_SITE_KEY` too: the Turnstile widget's site key, which is public. With none set, no token is sent, so a build without it can't sign in once CAPTCHA is on. Cloudflare's always-pass test key `1x00000000000000000000AA` works for dev. Three files exist: `.env.json` (the local stack), `.env.android.json` (the local stack from the Android emulator, at `10.0.2.2`) and `.env.live.json` (live). The simulator build is `flutter build ios --simulator --debug --dart-define-from-file=.env.json`.
- **The theme generator** is `tool/generate_theme.dart`. A test fails when the generated files are older than `tokens.json`. Never run `dart format` on `lib/core/theme/generated/`: it changes the files, and that test fails.
- **The local stack** runs only what the December build uses: the database, auth, the REST API, its gateway and Studio. Each one turned off in `supabase/config.toml` comes back when it's needed:
  - `local_smtp` (local email): back on since Sprint 4. Sign-in emails land in Mailpit at `http://127.0.0.1:54324`.
  - `realtime`: on since Sprint 5 (RSVP counts), and Sprint 8 (removals).
  - `storage`: on since Sprint 8 (group photos).
  - `edge_runtime`: on since Sprint 6 (`send-push`).
  - `analytics` (logs explorer): only when debugging needs logs.
- **Docker Desktop** keeps its disk image on the external Coding drive (`/Volumes/Coding/Docker/DockerDesktop`). Plug the drive in before starting Docker.
- **The project's home** is `/Volumes/Coding/Code/Rounds`. `~/Code/Rounds` is the old copy until it's removed.

From Sprint 0 (details in `docs/sprints/sprint-0.md`):

- **Icons** are the boards' own SVGs in `assets/icons/`, drawn by `AppIcon`.
- **"Sign in as"** and the empty tabs are built from the design system with no board. Since Sprint 11 the avatar in every tab's top bar opens Your profile, and Sign out is in Settings in every build.
- **Motions 13 and 15** come with the first screen that shows them. Sprint 1 built Pull to refresh and Field error.
- **Sheets:** the scrim only, with no sink behind, and a close button on every sheet. Padding follows the 24 screen boards (`space-6` sides, `space-4` gaps), not the Sheet preview.
- **Toast lifetimes** (3 s and 5 s) are an allowed exception, named once in `lib/core/theme/timing.dart`.
- **Amounts with no token** (hairlines, motion amounts, gestures, component amounts, timings) are named once, with their source, in hand-written files in `lib/core/theme/`.
- **Where a component README and a motion board disagree,** the motion board wins (sheet and toast timing, and from Sprint 1 the "Refreshing" label). The text field's label crossfades instead of scaling.
- **The phone-size tests** load Roboto from the Flutter SDK, so text is measured at real widths.
- **Every migration** revokes the default privileges and grants back only what it needs, because new tables and functions get every privilege by default.
- **The live project** is `jyjgugcyfsbuqwtfzuqo` (Canada Central), linked in `supabase/.temp/`.
  - The app runs against it with `.env.live.json` (git-ignored). The local stack keeps `.env.json`.
  - Live has no test people: a read-only check on Dec 9 found none with the seed's ids or an `@example.test` email. They were there once and were removed before; `scripts/review/remove_test_people.sql` removes them from any project that has them. "Sign in as" in a debug build against live finds nobody; it is for the local stack, where `supabase/seed.sql` keeps `test-person-local`.
  - Since Dec 7, nothing is pushed to live by hand: a release merged into `main` applies its migrations and functions to live, and a merge into `dev` applies them to staging, the persistent branch `staging-dev` (`mzmephyzwvhkipmqjeql`). `docs/RELEASES.md` has the flow.
  - This Supabase CLI aims at the local stack by default. Deploying functions and resetting live are on the deny list.
- **Git:** `main` is the release branch since Dec 6 (Caleb): every merge into it is a new build for users. Nothing is pushed to `main` or `dev`. Work is pushed to its own branch (`sprint-<n>/<topic>`), cut from `dev`, and reaches `dev` through a pull request that Caleb merges. A release is a pull request from `dev` into `main`; a fix for the live app goes on `hotfix/<topic>`, cut from `main`, merged into `main` and then into `dev`. Only Caleb asks for either. `CLAUDE.md`'s "Never" list says so, along with the live-project rule above.
  - `.claude/hooks/pre_bash.py` enforces it. Before a command runs, it blocks a push that would update `main` or `dev`, a commit on either, a pull request with no base named, a sprint branch's pull request into `main`, and `gh pr merge`.
  - It reads compound commands, `cd`, `git -C`, `bash -c` and git aliases. `scripts/selftest.py` covers each case.
- **CI** (`.github/workflows/ci.yml`, Caleb, Nov 28): a push that changes only files under `docs/` and Markdown files runs the names and references checks and the Flutter tests that read `docs/` or `design/`, found by searching `test/` for those paths, but only when every check on the push before it passed (Nov 29); otherwise, or for anything else, or a push the runner can't compare with the last one, it runs everything. Every push's run finishes; a newer push no longer cancels an older one (Caleb, Nov 29). The Flutter tests run in eight parts, one runner each (four until Dec 1, when each part had grown to 12 minutes). The parts are balanced by each file's seconds in `scripts/test_times.json` (`scripts/test_shards.py pick`), and each part uploads a "test times part N" report; refresh the file with `python3 scripts/test_shards.py times <reports>`. A new test file counts as the median until then. Since Sprint 3 the database job also runs `supabase db lint --fail-on error` and `supabase db advisors --type security --fail-on error`, the guards job runs a gitleaks secret scan, and Dependabot (`.github/dependabot.yml`) opens one grouped pull request a week for actions and pub packages, majors on their own.

From Sprint 1: decisions 1 to 31 in `docs/sprints/sprint-1.md`, plus the choices made within the rules. The ones a later sprint must know:

- **On iPhone every date and time is picked on a wheel** (decision 31): month, day and year in the phone's region order, and hour, minute and AM/PM (or 24-hour, as the phone is set), with ‹ › and Done above. Their text stops growing at the larger sizes, as iPhone's own wheels do. Built in Sprint 2. Android keeps its own pickers. A birthday's Year column starts with "No year".

- **Nobody can read `profiles.birth_year`,** its owner included. Name your columns, because `select *` on `profiles` is refused. The owner reads their year through `my_birth_year()` (Sprint 11).
- **Every SECURITY DEFINER function sets `search_path = pg_catalog, pg_temp`.** An empty search path still lets a caller's temporary types run as the owner (`supabase/tests/definer_search_path_test.sql`).
- **Server errors are told apart by SQLSTATE,** never by message text: RD001 to RD006, listed at the top of `20261128163602_create_crew_and_invites.sql`. A new function picks the next free RD code.
- **Limits the app shows live in `app_config`,** read through `LimitsRepository`.
- **Sprint 4 must add a limit on wrong invite-code guesses** before friends get the build (decision 13). It must also remove the test people's groups before removing the test people, because an owner can't be deleted yet, and look at Supabase's leaked-password protection, which is off on live (the security advisor flags it).
- **Android** uses Gradle 9.5.0, the Android plugin 9.3.1 and Kotlin 2.4.20, Flutter 3.50's template versions (decision 14).
- **Dates follow the phone's region** (decision 22). Put a date in the strings file as a `DateTime` placeholder with an intl format, and `lib/l10n/app_locale.dart` formats it in the phone's English region. Tests pump through `appLocalizationsDelegates` too.
- **Every phone-size test runs at 1x, 2x and 3.1x** (`phoneTextScales` in `test/support/app_harness.dart`, decision 28).
- **Shared patterns from Sprint 1's fixes:**
  - `LoadView` for a screen's first load, give-up and pull down;
  - `PinnedActionBody` for a step with a pinned main button;
  - `AppSectionHeading` for a `title-2` section heading, and its skeleton;
  - `SkeletonList(holds:)` to size skeleton rows from a real row, and a skeleton holds the tallest shape that can land;
  - `TextAndEnd` for words with something at their end (a chip, a button, a tile, a circle): the end part goes over or under the words once a word wouldn't fit, so a word breaks only when it is wider than its whole box;
  - every phone-size test ends with `expectNoBrokenWords` (`test/support/reachable.dart`), at 1x, 2x and 3.1x;
  - an `AppButton` that can load gets its `loadingLabel`: only then does it keep room for the loader while it rests. A button that never loads is the boards' width.

From Sprint 2: decisions 1 to 35 in `docs/sprints/sprint-2.md`, plus the choices made within the rules. The ones a later sprint must know:

- **Testing:** the full suite runs on CI, not locally. Builders run only the tests for the files they change, plus `flutter analyze` and `check_all.py` (decision 32). CI splits the Flutter tests in eight (four until Dec 1), every run finishes (no concurrency group, decision 33), each test fails after 2 minutes (`dart_test.yaml`) and each job has a time cap.
- **Never change the process's time zone in a test.** Use `FakeTimeZone` through `phoneTimeZoneProvider`. Tests of the system zone itself carry the `system_tz` tag and run in CI's first part, one process per zone. A changed zone mid-run is what set off the endless midnight timer that hung CI.
- **Read time through `Clock` and `PhoneTimeZone`, ids through `IdMaker`.** Format `zone.wallClock(moment)`, never `toLocal()`. An event with a time is an exact moment (`starts_at`); a day-only event is a date (`starts_on`).
- **Events errors are read by SQLSTATE alone; signed out is `notFound`.** Read single rows as a list of one (`.limit(1)`), not `.maybeSingle()`, which loses the code. RD007 `event_not_found`, RD008 `event_id_taken` (the form retries once with a fresh id).
- **Motion keeps its length under the phone's Reduce Motion.** Controllers use `ReduceMotion.behavior`; routes use `KeepsMotionLength`; implicit animations use the `Kept*` widgets, never Flutter's own `Animated*` or `TweenAnimationBuilder`.
- **Wheels and forms:** a picker that fills a form goes through `pickEventDay`/`pickEventTime` (or `showBirthdayWheel`), inside a `WheelRoom`, opened from the row's own context. Only the parts of a page that read a form should listen to it.
- **Motion 14 is `CardOpenRoute`/`CardOpener`,** not the `animations` package (removed). A card-opened page sits on the tab's navigator; don't call `GoRouterState.of` inside it.
- **Reviewers, the access auditor and, since Sprint 4, the test writer run on Sonnet** (`model: sonnet` in their agent files). The builders and the schema architect stay on the main model.

From Sprint 3: decisions 1 to 27 in `docs/sprints/sprint-3.md`. The ones a later sprint must know:

- **Nobody reads a Secret Santa pair but its giver,** the host included, enforced by `ss_assignments`' one policy. A wish list reads for its owner and, after the draw, their Santa. Any change to these tables reruns `/rls-audit` and `secret_santa_secrecy_test.sql`.
- **Nothing changes after the draw:** answers, pairs, the gift limit and the Secret Santa switch are all refused with RD009. Only wish lists stay editable.
- **New errors** RD009 to RD013. Sprint 4 added RD014; the next free code is RD015.
- **Limits that change with a number** use `enforce_max_value`, the twin of Sprint 1's `enforce_max_length`.
- **Person and short-list tiles** are `AppTileGrid` with `AppPickTile` (Motion 19). Repeats (Sprint 5) and reminder times (Sprint 11) reuse them.
- **A paragraph whose widest word won't fit shrinks** (`WidestWordFits`, through `OneWordFits`) rather than breaking a word or taking a size-test exemption.
- **Links open through `LinkOpener`** (`lib/core/links/`), http and https only.
- **A face on a plum ground gets an `on-plum` ring** when its own colour is plum; nobody's colour changes.
- **Local-stack runs leave drawn swaps behind;** reset (`supabase db reset --local`) before `supabase test db`.

From Sprint 4: decisions 1 to 24 in `docs/sprints/sprint-4.md`. The ones a later sprint must know:

- **Sign-in goes through `EmailCodeSignIn`** (`emailCodeSignInProvider`). The router follows `sessionStateProvider` (signedIn, signedOut, lapsed) through `routeGateProvider`, never the person and the lapse side by side.
- **Sprint 13's link plugs in where `sendCode` says "Sprint 13".** The strings to change back carry "Sprint 13: link". Apple and Google are `SignInMethod`s switched off in `AppConfig`: a button shows only for a method that's on.
- **"Sign in as", the test people and `TEST_PEOPLE_PASSWORD`** sit behind compile-time `kReleaseMode` guards. `scripts/check_release_guards.py` fails a use outside them. A new use has to be added to its list with a guard.
- **A wrong invite code returns null from `join_group`;** RD004 is retired, never reused. RD014 `too_many_code_tries`; the next free code is RD015.
- **Wrong and expired codes look the same to Supabase** (`otp_expired`). The phone tells them apart with `CodeSends` and the `Clock`.
- **Code timing** is in two places that must agree: `SignInTiming` in `lib/core/theme/timing.dart`, and Supabase's `otp_expiry` (600) and `max_frequency` (60s), locally in `config.toml` and on live in the dashboard.
- **Live's email templates:** both Magic Link and Confirm signup need the code-only template from `supabase/templates/`.
- **The local stack:** `supabase/.temp/rest-version` pins a PostgREST image that doesn't exist. Move it aside for `supabase start` and resets, then put it back. The local-stack tests send six emails a run, against 30 an hour.
- **Apple's reviewer** is the address in `REVIEWER_EMAIL` at build time. It signs in with a password set on live. The password is never in the repo.

From Sprint 5: decisions 1 to 31 in `docs/sprints/sprint-5.md`. The ones a later sprint must know:

- **An event is past when `ends_at <= now`** (decision 8). The server sets `ends_at` as midnight after the event's local day in `time_zone`. Read Upcoming and Past by it, never by the start.
- **`update_event` replaces everything:** send the repeat and the zone on every edit, or the repeat becomes Never.
- **Cancel is a status.** RD015 `event_cancelled` refuses answers, edits and Secret Santa setup on a cancelled event. The next free code is RD016.
- **The next event in a series** is made by `make_next_repeats` on `pg_cron` every 15 minutes. Nobody but the owner can run it, and tests call it with a chosen `at`.
- **Live answers** come from Realtime on `rsvps` through `LiveAnswers` and `SupabaseAnswerChanges`. A screen listens inside `WhileShown`, which stops while it's hidden or the app is in the background. A change only signals; the screen reads again.
- **Maps and calendar** go through `MapsOpener` (`lib/core/maps/`) and `CalendarAdder` (`lib/core/calendar/`). The phone's time-zone name comes through `PhoneZoneName`.
- **Shared from Sprint 5:** `AppStepper`, `AppViewSwitch`, `Unfold`, `TapSlop`/`TapSlopScope` (a 44 pt reach that doesn't grow the layout), and `AppChip`'s `landing` and `easesTone`.
- **Parallel builders:** set the names and interfaces first, then run the builders in parallel worktrees and merge them (Caleb, Nov 30).

From Sprint 7: decisions 1 to 29 in `docs/sprints/sprint-7.md`. The ones a later sprint must know:

- **An event can be a date poll** (`status` `polling`): `Event.start` and `endsAt` are null while it has no day. Code that only sees dated events reads `Event.datedStart`, which throws for one with no day. `EventDetail.poll` carries the days and votes, kept after the pick.
- **Upcoming includes open polls,** first (`phoneOrder`) and at the head of This week; they are never Up next. A poll cancelled before its pick is in no list.
- **Poll writes go through `PollsRepository`** (`createPoll`, `vote`, `pick`); a poll is read as an event. `FakePollsRepository` sits on `FakeEventsRepository` (`addPoll`, `putVote`, `putPick`), and `pumpApp(..., polls:)` overrides it.
- **New errors:** RD018 `event_polling` (an answer, edit, Secret Santa step or RSVP nudge on a poll), RD019 `poll_closed`, RD020 `day_passed`. The next free code is RD021.
- **"Past" for a poll's day is whole days in the event's zone:** today can be offered and picked after its time has passed.
- **Only active members count** in a poll's counts, grid and Going.
- **Shared from Sprint 7:** `DateTile`'s `mostCan` tone, `AppChoice`'s `small` look, `showPlaceSheet`, `PollLimits`/`pollLimitsProvider`, `AppIcons.poll`.

From Sprint 6: decisions 1 to 26 in `docs/sprints/sprint-6.md`. The ones a later sprint must know:

- **Every push goes through one writer,** `notify_people(recipients, kind, event_id, actor_id, data)`. It writes the bell's row first, for active members only and never the actor, and the rows wake `send-push`. A new kind needs:
  - the kind in `notifications.kind`'s check;
  - a `PushKind`;
  - its `push*` words in the strings file (then `python3 scripts/export_push_words.py`);
  - its inbox sentence.
- **Push words are `push*` keys in the strings file,** exported to `supabase/functions/send-push/push_words.json`; `check_push_words` fails when they differ. An app string must not start with `push` (the banner's "now" is `inAppBannerNow`).
- **`notifications.data` holds snapshots:** `title`, `actor_name`, the start (`starts_at` or `starts_on`) and `time_zone`, plus `changed` or `lead`. It holds exact moments, never written-out times, and never a Secret Santa pair.
- **Reminders** are rows in `reminders`, rebuilt by triggers. `queue_due_reminders` runs on `pg_cron` every minute. Settings (Sprint 11) changes `notification_prefs.lead_times`, which rebuilds them, and `send-push` already reads the switches.
- **Firebase starts only with its build-time settings** (`FIREBASE_*` in `.env.json`). Without them the app runs on `NoPushMessages`. Phone-side push code depends on `PushMessages`, `PushPermission`, `NotifyAskStore` and `DeviceRepository` (`lib/core/pushes/`), so tests use fakes.
- **The test harness takes the push fakes** (`pushPermission`, `notifyAsk`, `devices`, `pushMessages`). Allow notifications is answered by default, so a set-up person opens on the tabs.
- **New errors** RD016 `nudge_too_soon` and RD017 `nothing_to_nudge`. The next free code is RD018.
- **Shared from Sprint 6:**
  - `NudgeButton` (Motion 12's Nudge, for Money and polls);
  - `AppPushBanner`;
  - `NewDot`'s `size`;
  - `AppIconButton`'s `iconMotion` and `dotMotion`;
  - `RowHairline`'s `endInset`.

  A one-word `AppButton` label shrinks to fit rather than break.
- **Agents' worktrees** live in the main folder's `.claude` worktrees folder, or an agent's scratchpad. The repo checks skip any folder that is another git worktree.
- **Agents read in ranges (Dec 2).** All five agent files in `.claude/agents/` now have a "How to read" section:
  - trust the brief;
  - `grep -n` to find a spot, then read only that range, never a whole file;
  - read each file once;
  - cut tool output short.

  A subagent's cost is its steps times its context. Sprint 10's largest builder reached 442k tokens of context and used 53.9M tokens, about $16 at API prices; the sprint's 14 agents came to about $73. So keep each builder's slice narrow, and put the contract and the decisions it needs in its brief.
- **CI's database job** starts the stack with `-x edge-runtime`.

From Sprint 8: decisions 1 to 26 in `docs/sprints/sprint-8.md`. The ones a later sprint must know:

- **Removing and leaving set `left_at`,** and every policy keys on `is_group_member`, so the person loses the group at once. A person always reads their own membership rows, and `memberships` is in Realtime: the phone listens in the tab shell (`live_membership.dart`) and moves to Join or start a group. Removing also ends the group's invite code.
- **The owner's and members' calls** are server functions (`rename_group`, `remove_member`, `leave_group`, `transfer_ownership`, `replace_group_invite`, `set_group_photo`); `groups`, `memberships` and `group_invites` are still never written directly.
- **`blocks` is read by the blocker alone.** Sprint 9 hides a blocked person's messages from the blocker with it, and fills `reports.message_id` and `message_body`.
- **Photos:** pick through `PhotoPicker` (`lib/core/photos/`), store through `GroupPhotoStore`; `groups.photo_url` holds a path in the private `group-photos` bucket, read through a signed link (`groupPhotoLinkProvider`). Sprint 11's profile photos can follow the same shape.
- **The birthday push** is written by `queue_birthday_pushes` on `pg_cron` every 15 minutes, at 09:00 in each recipient's zone, skipping anyone with `birthday_reminders` off. Sprint 11's Settings switches that column; `birthday_reminders_on()` reads it.
- **New errors:** RD021 `not_owner`, RD022 `owner_must_transfer`, RD023 `member_not_found`, RD024 `photo_not_found`, RD025 `report_not_found`, RD026 `report_resolved`. The next free code is RD027.
- **A too-wide word shrinks a shared title rather than break** (Caleb, Dec 1): `EmptyState` and `ErrorState`'s headings, a setting row's `AppListRow` title and `AppSheetPanel`'s title go through `WidestWordFits`. A size test no longer needs an exemption for those; a thing's row title still ends in "…".
- **Group settings' working state** watches `manageControllerProvider` (a `ManageWork`: the job, and the member for a Remove) and shows `ManageWorking` on the row.
- **Shared from Sprint 8:** `GroupMark` and `GroupCard`'s `mark`, `DateTileState.birthday`, `AppTileGrid`'s `columns`, `NextBirthday` and `upcomingBirthdays`, `AppIcons.block`, `flag`, `camera`, `leave` and `settings`. The test harness takes `blocks`, `reports`, `photoPicker` and `groupPhotos`.
- **The local data:** a reset leaves only the seven accounts. Sprint 8's local-stack test, run on a fresh reset, leaves Sam owning The Usuals with Jordan and Taylor, Game night on Jan 15, and Alex in no group: a good place to try the app on the simulator.

From Sprint 9: decisions 1 to 28 in `docs/sprints/sprint-9.md`. The ones a later sprint must know:

- **Chat writes go through server functions,** never directly: `send_message` (keyed by the phone's `client_id`, so a retry never posts twice), `delete_message`, `report_message`, `set_chat_muted`, `mark_chat_read` and `chat_summary`. `event_messages`' policy hides anyone the reader blocked, so Realtime and every read obey it.
- **Grey lines** come from `chat_follows_event`, a trigger on `events`. A change to an event's time, place, cancel or pick writes one, with a snapshot in `event_messages.data`. Word it through `chatLineText`.
- **A cancel deletes the chat at once,** and `clear_old_chats` (`pg_cron`, every 15 minutes) deletes it `chat_keep_days` after `ends_at`. Sprint 12's bring list goes on a cancel the same way. Its words go back into the cancel sheet beside "The chat goes with it."
- **The bell keeps one `chat_message` row per person per chat** until it is read (`notify_people` merges them), and each message still pushes once (`claim_chat_pushes`). Sprint 11's switch for all chats is `notification_prefs.chat_messages`, which `send-push` already reads.
- **Chats are kept on the phone** (`ChatThreadCopies`, `shared_preferences`, key `chat_copy:<person>:<event>`, the last 200 messages), replaced on every online read. A failed read never removes a thread on screen. Sprint 11's sign out and delete account should clear the copies, with the outbox.
- **Tab switches from inside a tab go through `TabSwitch`,** the tab bar's own path, not `context.go`.
- **Birthdays within 30 days** (`birthdaysSoon()`, `birthdaySoonDays`) show on Events' Upcoming and Home. Crew shows the next three however far (Caleb, Dec 2).
- **Online status:** read it through `isOnlineProvider` (`lib/core/connectivity/`, on `connectivity_plus`), treating "loading" as online. Sprint 10's Pay and Nudge are off offline through it. Tests take `online:` through `pumpApp`.
- **Waiting messages** are in `ChatOutbox` (`shared_preferences`, key `chat_outbox`), each with its `authorId`. An app-wide sender in the tab shell drains them when the phone comes back. Sprint 11's sign out and delete account should clear the outbox.
- **Screens over the tab bar** go on the root navigator through `AppTab.coveringRoutes`, as the chat does. A screen there needs its own `ToastHost`.
- **The phone's own menu** is `ContextMenuController` with `AdaptiveTextSelectionToolbar`. Its words stop growing at `phoneMenuTextScaleMax`.
- **A chat push gets the bell's dot only** (`BellMotion.ring(swing: false)`). Any other kind that doesn't need you should do the same.
- **New errors:** RD027 `message_not_found`, RD028 `not_your_message`, RD029 `not_reportable`, RD030 `client_id_taken`. The next free code is RD031.
- **Shared from Sprint 9:**
  - `ChatClearing` (the countdown, one count for every screen);
  - `OfflineBanner.offline(oneLine:)`;
  - the back button's optional name style;
  - `AppIcons.clock`, `bellOff` and `send`.

  The test harness takes `chat`, `chatOutbox` and `online`, and `FriendPhones` shares one chat.
- **The local data:** Sprint 9's local-stack test leaves two chat events, one cancelled. Reset first, and run Sprint 8's local-stack test to get back Sam owning The Usuals with Jordan and Taylor.

From Sprint 10: decisions 1 to 53 in `docs/sprints/sprint-10.md`. The ones a later sprint must know:

- **Money writes go through server functions,** never directly: `add_expense` (the phone's id; a retry returns the first row), `update_expense`, `delete_expense`, `mark_paid`, `undo_mark_paid`, `send_balance_nudge`, `set_pay_links`. The reads `money_balances`, `balance_items`, `money_activity` and `expense_people` run as owner so someone who left is still named.
- **Amounts are whole cents everywhere,** and every amount on screen goes through `MoneyWords` (`strings.amount`, `strings.amountWithCents`).
- **Nothing is netted:** `mark_paid(person, direction)` marks every unpaid share one way between two people; Undo sends back the `paid_at` it returned.
- **An event with unpaid shares can't be deleted** (`refuse_delete_while_owed`). Sprint 11's delete account must leave a person's shares on the books (the profile is scrubbed, not deleted).
- **Pay links:** `profiles.venmo`, `cashapp`, `zelle`, read by group-mates; written only by `set_pay_links`. The fields are `PayLinksFields` (`lib/features/pay_links/`), for Sprint 11's Edit form. Whether someone was asked is `PayLinksAskStore` (`shared_preferences`); Sprint 11's sign out should clear it with the chat outbox.
- **Balance nudges** are `nudges` kind `balance` with no event, once in 24 hours per pair (`NudgeTiming.onceIn`). Nudge in a list opens Owed to you (`MoneyNudgeLink`); only Owed to you's sends.
- **A push's `data` can carry `expense_id` and `actor_id`** (`send-push` reads `actor_id` since Sprint 10). `PushKind.needsYou` decides whether the bell rings.
- **Setup is three steps:** Your profile, Pay links (`/profile/pay-links`), Join or start (under it).
- **New errors:** RD031 to RD038. The next free code is RD039.
- **Shared from Sprint 10:** `BalanceRow`, `PayLinksCard`, `OfflineStrip`, `UnfoldingList`, `HeldUnfold`, `TileNameRoom`, `DateTileState.raised`, `AppTextField`'s `leading`, `AppTopBar.steps`' Skip, `NudgeButton`'s `opens`, `MoneyFace`. The test harness takes `money` (`FakeMoneyRepository`).
- **Parallel reads:** waiting on two requests with a record's `.wait` throws a `ParallelWaitError`; unwrap it (`SupabaseMoneyRepository._both`) so the error's code is read.

From Sprint 11: decisions 1 to 38 in `docs/sprints/sprint-11.md`. The ones a later sprint must know:

- **Your profile and its pages open inside the tab they came from:** `AppRoutes.youOn(tab)`, with Settings, Calendar feed and Group settings under it. A new tab adds `_youPage()` to its routes. Leaving a tab on any of them brings it back on its root screen, and the dropped pages go at once (`QuietTabReset`, read by `PushPage`), so only the tab's crossfade shows (Caleb, Dec 2).
- **Group settings takes its back label** (`ManageScreen(back:)`): Crew from the group card on Crew, Profile over Your profile, Settings over Settings.
- **Settings writes go through server functions:** `set_notification_prefs` (lead times stored once each, in the order week, day, hours), `set_calendar_birthdays`, `replace_calendar_link`, `set_profile_photo`. Read with `my_notification_prefs`, `my_calendar_feed`, `my_birth_year`.
- **Delete account** is `delete_account`: it refuses an owner (RD022), scrubs the profile to id and first name with `deleted_at`, removes the rest (RSVPs, votes, chat messages, wish lists, phones, reminders, settings, blocks, nudges), keeps costs and shares, and deletes the sign-in. `profiles` no longer cascades from `auth.users`; `refuse_deleted_account` blocks an old sign-in. The phone deletes the photo first.
- **Sign out clears the phone** (`SignOutFlow`): the push token, the person's outbox entries, saved chats (`ChatThreadCopies.clear`) and the pay links ask (`PayLinksAskStore.forget`). A failing clean-up step never stops the sign-out.
- **The calendar feed:** the link is `AppConfig.calendarFeedBase` plus the 48-hex token. Until the domain it is the Supabase function's own address (`/functions/v1/ics`). `calendar_feed(token)` runs for the service role only. Phone-side opening goes through `CalendarSubscriber`.
- **Photos:** `profile-photos` bucket, `profiles.avatar_url` a path, read through `profilePhotoLinkProvider` (a signed link, 7 days). `AppAvatar(personId:)` looks a photo up; the initial shows while it loads or if it fails. Invalidate `profilePhotoPathsProvider` after saving one.
- **The birthday push** goes 7 days before, only for someone with Birthday reminders on: that switch now means "tell my group about my birthday" (decision 5).
- **Balance reminders** gates `balance_nudge` and `balance_paid`; `expense_new` always goes (decision 4).
- **App config:** `versionName`, `webBase` (`WEB_BASE` at build time), `termsPage`, `calendarFeedBase`, `helpEmail` (empty, so Help and contact is hidden).
- **Shared from Sprint 11:** `showAppConfirmSheet`, `PayLinkRow`, `tabOfPage`, `AppSheetRoute`'s rule that a working sheet can't be dragged away, `AppIcons.help`, `document` and `trash`. The test harness takes `you`, `settings`, `account`, `helpMail`, `settingsLinks`, `calendarFeed`, `calendarSubscriber`, `profilePhotos` and `profilePhotoStore`.
- **No new error codes.** The next free code is still RD039.
- **The local data:** `you_local_stack_test.dart` deletes Taylor's account, so reset after it. A reset leaves only the seven accounts, and signing in goes through setup.

From Sprint 12: decisions 1 to 33 in `docs/sprints/sprint-12.md`. The ones a later sprint must know:

- **Every bring list change goes through a server function:** `add_slot`, `claim_slot`, `unclaim_slot`, `remove_slot`. Nobody writes `slots` directly; members read through `is_group_member`. One claim per person per event is a partial unique index, so a race has one winner (RD041 for the other).
- **Triggers:** `check_slot_count` (30 per event), `clear_slots_on_cancel` (a cancel deletes the list, beside the chat), `release_claims_on_leave` (on `memberships.left_at`, so leaving, removal and Delete account all free a claim).
- **`events.bring_list_on`** goes through `create_event` and `update_event` (`bring_list_on`, default false), and `make_next_repeats` copies it. A new event argument goes through all three.
- **The bring list in the app:** `bringListProvider` is the server's list; `BringController` lays claims, Undos, removals and adds over it while they save, and `shownBringListProvider` is what the screen and the card show. Tiles keep their places until a pull down (`BringList.sorted`); a list-changed problem reads the list again in place (`BringList.inPlaceOf`).
- **The route** is `AppRoutes.bringOn(tabRoot, eventId)`, on the Home and Events tabs (`_bringPage()` in `app_tabs.dart`). A new tab that opens events adds it.
- **`slot_removed`** opens the bring list from the push and the bell; its words are in `send-push/words.ts` and the strings file, checked by `check_push_words.py`.
- **Limits** come from `app_config` (`slot_label_max_length` 40, `slots_max_per_event` 30) through `bringLimitsProvider`.
- **Error codes:** RD039 to RD044 are the bring list's. The next free code is RD045.
- **Parallel builders** start their worktrees at `origin/dev` (`origin/main` before Dec 6), not the sprint branch: each brief names the contract commit to reset to. Two builders adding the same string merge into duplicate keys without a conflict, so check the strings file after merging.
- **The local data:** after a reset the local database has only the seven accounts. On Dec 4 it was seeded by hand for the simulator (The Usuals, Friendsgiving with six things); the database tests need a reset after the local-stack tests.

From Sprint 13: decisions 1 to 23 in `docs/sprints/sprint-13.md`. The ones a later sprint must know:

- **Links:** `InviteLinks` builds and reads every invite link; `WEB_BASE` switches them, the email link (`AppConfig.emailRedirect`) and Terms to `roundsapp.net` together. `rounds://` stays registered as the fallback, and Flutter's own deep linking is off (`app_links` hears links; `supabase_flutter` takes `rounds://auth` itself).
- **Getting in from an invite:** the pending invite (`PendingInvite`, kept on the phone, read in `main()`) sends someone with a profile and no group to the joining place (`AppRoutes.inviteJoining`). With it, Your profile shows no step dots and skips Pay links. It is forgotten once in a group, or on sign-out. The seen invite (`SeenInvite`) only fills in Join or start's code field.
- **Apple:** iPhone only. Its button keeps Apple's proportions (title 43% of the height). A large button beside it takes the same size and regular weight (`AppButton.matchesAppleTitle`).
- **Android is on hold:** to bring it back, see `web/README.md`'s "Android, on hold".
- **The secret scanner:** `.gitleaksignore` lists only the publishable key's one finding in `web/join/index.html` (decision 23). Editing that line makes CI flag it again, for a fresh look.
- **The launch cover** (`lib/core/launch/`) reads the first open in `main()` (`firstOpenProvider`). The native launch screens are plain plum, and iOS's status bar is light over them.

From Sprint 14: decisions 1 to 8 in `docs/sprints/sprint-14.md`. The ones a later sprint must know:

- **Two themes from one set of names.** `AppColors.light` and `.dark` are generated together. A widget reads `context.colors` and never asks which theme is showing (`check_dart.py`). A new colour token needs both values in `tokens.json`.
- **Light-only pieces** go in `KeepLight`: the launch cover, Welcome and the QR tile. Anything else stays themed.
- **The phone's own pieces** read `context.systemLook`: the bar icons over `bg`, and Apple's button style. A screen on another ground still puts its own `AnnotatedRegion` (`SystemBars.onPlum`).
- **A route with a scrim** uses the `ThemedScrim` mixin (`startScrim` in its constructor, `watchScrim` around its page), so the scrim follows a live switch.
- **The contrast test** lists the boards' text and icon pairs. A board that sets a new colour on its own ground fails it until the pair is listed and passes.
- **The launch:** `LaunchCover` (Motions 1 and 25) and `LoadInCover` (Motion 26) wrap the app in `lib/app.dart`. Anything that should wait for the cold start's opening reads `startUpArrivalProvider`'s cue (Home and the tab bar do, through `ArrivalCue` and `TabBarArrival.cue`). Home must call `homeReady()` once its first read lands, or the spin waits for the 10-second cap. A new way in from outside (like a push or a link) should call `broughtBackProvider.mark()`, so coming back doesn't play the load-in.
- **Appearance** is kept on the phone (`lib/core/appearance/`) and read in `main()`. The app root's `themeMode` comes from `themeChoiceProvider`, so anything that needs the theme reads `context.colors`, never the phone's brightness.
- **Invite to group** lives in Home and Crew (`AppRoutes.inviteOn`) and reads its tab with `tabOfPage`.
- **Dark boards are the light markup** with `data-theme="dark"`, apart from `DarkWelcome`, which is light. A new board check can compare against either.

## For the source docs on claude.ai

Decisions to carry back, so the docs and the repo agree:

- **Sprint plan, Sprint 17:** name the tables (`event_guests`, `event_links`); "the guest's share of the cost" on the guest event page waits for Sprint 21; the Secret Santa question and compact tiles were built in 16.6. **Spec:** the data model rows were added here on Dec 9 (Caleb's edit); copy them to the claude.ai spec.
- **V2 build notes, set 2:** the guest token, web guests claiming from the bring list, Make it a round moving the one-off into the group, and the More button if Caleb keeps it.

- **Sprint plan (the V1.5 re-plan):**
  - paste the 16.5 and 16.6 entries and the v2 table rows from `docs/sprints/v1.5-entries-draft.md`;
  - take the Secret Santa question (its build line, Motions 35 to 37 and its "Done when" line) out of Sprint 17;
  - take circles out of Sprint 24, which keeps carpools;
  - say the first release is 1.5.0;
  - then refresh `docs/plan/sprint-plan.md`, and delete the draft.
- **Sprint plan, 16.6's Builds and "Done when":** the question shows under the RSVP after any answer and stays until the draw; the Secret Santa card sits above Who's coming, once you're in or to the host; and every tab goes back to its root after 30 minutes away (Sprint 16.6's decisions 5 and 8 to 10). Motions 35 to 37 no longer apply as drawn.
- **Build notes, the event page:** the question shows on the event page only, not on Home's RSVP; the Secret Santa card's place and who sees it (decision 9); the whole Who's coming card opens the guest list (decision 11).
- **Build notes, the Secret Santa screen:** no "Are you in?"; a Secret Santa nudge opens the event page (decision 10).
- **Build notes and boards, set 9 (the bring list, Sprint 16.6's decisions 12 to 16):** rows, each its own card, against set 9's "Don't use rows or tags for them"; the small Claim and Undo; a claim that rises and pops (Motion 20 draws one crossfade); the event page card's four, then "N more"; Add pinned at the bottom above the tabs from an empty list on, against `MvpBringEmpty`'s open field; new things growing in under the rest (Motion 15). `MvpBring`, `MvpBringEmpty` and `MvpEvent`'s Bring list card draw the old tiles.
- **Build notes, the event page:** once picked, I'm in is `mint` and Not this year `danger`, while the RSVP's pick stays plum (decision 12).
- **Boards:** `MvpSantaEventAsk`, `MvpSantaEvent`, `MvpSanta` and `MvpSantaIn` draw the old flow. `design/` is read-only here; a redraw is Caleb's call.
- **Sprint plan, 16.5's Builds:** "two-per-row tiles with the round mark" should read "with their faces", as `V2CircleCrew` draws it.
- **Spec, data model (Sprint 16.5):**
  - the `circles` and `circle_members` rows and `events.circle_id` are in (Caleb, Dec 8); fix the missing space before `creator_id` in the copy;
  - still to add: RD048 to RD051, `circle_name_max_length` in `app_config`, `can_see_event` as the one event access check, and `event_audience` for who an event reaches.
- **V2 build notes, set 8:**
  - Who's it for hides when you're in no circle, and on Edit;
  - circle marks rotate mint, sunny, coral and lavender;
  - a circle's events open inside the Crew tab.
- **Design, set 8:** the three undrawn states (Delete circle, a circle with nothing planned, a circle that's gone) want boards, if Caleb keeps them.

- **V2 Screen Plan and boards, set 1 (Sprint 16):** there is no Settings tab. `V2ManageMute`'s "This group" rows move into Manage group (Mute above Leave), and its "You" rows stay in the profile with a new Your groups row. The boards were redrawn on four tabs with the profile circle on Dec 8 (PR 53, canvas `1796785455-df43`); the V2 Screen Plan's words, and set 2's one-off Settings tab, still need a new home.
- **V2 build notes, set 1:** Your groups opens a group's settings over the list, without switching; and every switch, wherever it starts, plays Motion 18.
- **Sprint plan, Sprint 16:** Mute lives in Manage group, not a Settings tab. Its Done-when line 3 now reads: one group still shows the selector, whose menu offers Start or join a group (Sprint 16.6's decision 18).
- **V2 build notes and boards, set 1:** the selector shows with one group; `V2SelectorHome` and Home's one-group boards draw the wordmark (decision 18).
- **Spec, data model:** `memberships.muted` (private to its owner), `notifications.group_id` (a birthday takes the oldest shared group), `my_groups()`, `set_group_muted`, and the per-group money and poll overloads.
- **Design, Avatar README:** colours are picked from the account id, out of fifteen (already in the README since Dec 7). Group tiles rotate lavender, sunny-tint, mint-tint and coral-tint by place.

- **Build notes, final pass (Sprint 15):**
  - the version check lets the app through when the server can't say;
  - Try again stays on No connection while it checks;
  - Home's offline banner shows over live plans too;
  - "Back online" lasts 2 seconds.
- **Spec (Sprint 15):** Home's last load is kept on the phone per person, dropped at sign-out, Delete account and leaving the group.
- **Sprint plan, Sprint 15:** the entry's "Done when" line 3 needed Home's saved plans, which the entry didn't list; add them to the entry's Builds.
- **Design, OfflineBanner:** the README's `space-3` against `MvpHomeOffline`'s `space-2`; and the one-line saved time dropping under the title when it doesn't fit.

- **Spec, data model (Sprint 14.5):**
  - RD047 `too_many_writes`;
  - the `app_config` keys `rate_*_max_count`, `rate_window_minutes`, `invite_code_address_misses_*`, `photo_folder_max_count`, `chat_clear_lookback_days` and `cron_runs_keep_days`;
  - one open report of a person per reporter;
  - the session in the Keychain and Keystore;
  - the Turnstile token on email and password sign-in, and not on Apple's.

  (`rate_counts` is already in, Caleb, Dec 6.)
- **Build notes and spec, the calendar feed (Sprint 14.5, decision 22):** on the domain, `/ics/*` is a 302 redirect to the `ics` function, since Pages can't proxy to another domain. The link stays `<domain>/ics/<token>.ics`.
- **Sprint plan, Sprint 14.5 (Sprint 14.5's note):**
  - decision 4 came out the other way: Apple sends no token, and the password sign-ins do;
  - "the email step sends a Turnstile token" also covers resend, the reviewer's password and Sign in as;
  - the limits' values (1);
  - not counting device re-registers, polls, the repeats job and retries (6, 7).
- **Build notes, set 5 (chat):** pages of 100, older loading before the top, and the New line within the first page (14, 15). Copies without a clear day are dropped at start-up (16).

- **Build notes, the launch (Sprint 14's decisions 13 to 21):** what "ready" means; the iPhone card being native; the bell dot and New chip not built; one circle opening for both; Home's cascade order; `AppConfig.loadInAfter`.
- **Sprint plan and build notes, against "no switch inside Rounds":** Settings has Appearance (Automatic, Light, Dark), kept on the phone (Caleb, Dec 5; decision 9). A board for it is wanted.
- **Sprint plan, Sprint 1's decision 1:** Home's Invite buttons now open Invite to group over Home, not on the Crew tab (Caleb, Dec 5; decision 10).
- **Build notes, Sprint 11's decision 28:** an unpicked reminder time has its words in the middle, as `MvpSettings` draws it, with the tick's room opening as it pops in (Caleb, Dec 5; decision 11).
- **Sprint plan, Sprint 14 (Sprint 14's note):** the switch at once with no cross-fade (2); the Android navigation bar see-through, its buttons following the theme (3); the contrast test's pairs taken from the boards (6); the web legal pages left light (left out).
- **Build notes, dark mode pass:** Motion 2's mark landing in Home's own colours on a dark Home (4); photos needing nothing, since the boards' light island wraps a stand-in (5).
- **Design system, from Sprint 14:** the text field's `plum` ring at about 3.1 to 1 in dark (open question); "Make a new link" underlined, not on the board.

- **Sprint plan, Sprint 13 (Sprint 13's note):**
  - the six decisions before the build: build now with the domain as one setting, Apple on iPhone only, the preview as drawn with a cap, expired showing only who to ask, `rounds://`, the other-group screen;
  - the domain `roundsapp.net` and Cloudflare Pages (11);
  - Android on hold (13);
  - Join or start filling in an opened invite's code (16);
  - the Start early item "the domain" is done (Dec 4).
- **Spec, data model (Sprint 13):** `invite_preview` and its columns; RD046; `app_config`'s three `invite_preview_misses_*` values. (`invite_preview_misses` is already in, Caleb, Dec 4.) Deep links: `rounds://` beside the domain's links.
- **Build notes, set 1:**
  - Share carries the link and the code, and Text it the link (12);
  - the sign-in email's design (14);
  - Continue with email matching Apple's title size (15);
  - the expired, other-group and too-many-tries words (18).
- **Design system, from Sprint 13:**
  - Apple's button title is 43% of its height, bigger than the boards' text stand-in (15);
  - the QR's sizing (19);
  - no board for the joining place, the other-group state or the email.

- **Sprint plan, Sprint 12 (Sprint 12's note):**
  - the eight decisions made before the build (1 to 8): one order for everyone with the host claiming like anyone, Add turning into the field in place, your own open things getting the ×, asking first only for a friend's claim, switching off keeping the things, `slot_removed` always sending, 40 characters and 30 things, anyone in the group claiming whatever their RSVP;
  - claims freed when someone leaves, the things they added kept (12); the next repeat copying the switch but no things (14);
  - the card before Secret Santa, and not on the past-event page (30).
- **Spec, data model (Sprint 12):** `events.bring_list_on`; `slots` with its columns and one claim per person per event; `create_event` and `update_event` gaining `bring_list_on`; the `slot_removed` kind with `data.label`; `app_config`'s `slot_label_max_length` and `slots_max_per_event`; RD039 to RD044.
- **Build notes, the bring list:** the toasts (20); the way-back pages for off, cancelled and not found (25); the remove sheet's words, including when the claimer left (24); the cancel sheet mentioning the bring list (32).
- **Design system, from Sprint 12:**
  - `MvpBringHost` and `MvpEvent` draw claimed things first, against the one order (1, 16);
  - the face's pop scales an initial, against rule 6 (28);
  - "You're bringing" lowercases the label, and the foot names an open thing (21, 22);
  - the card's bottom padding, `space3` on the board (17);
  - no board for the remove sheet (4), the push and bell words (15), or the empty state's foot placement (26).

- **Sprint plan, Sprint 11 (Sprint 11's note):**
  - the nine decisions made before the build (1 to 9): the domain as one config value with the feed on the function's address until then, Caleb deploys `ics`, delete account as one server function with the profile kept scrubbed, Balance reminders covering paid-you-back, Birthday reminders meaning "tell my group" a week before, photos on every face, the development sign-out gone, the help address empty for now, Turn on asking the phone first;
  - the group card opens Group settings over Your profile, and the owner's sheet opens it over Settings (17);
  - a tab left on Your profile comes back on its root screen (38);
  - what an owner who is the group's only member does on Delete account (the open question).
- **Spec, data model (Sprint 11):** `profiles.avatar_url`, `ics_token`, `ics_birthdays`, `deleted_at`; the `profiles` foreign key to `auth.users` dropped; the `profile-photos` bucket; `notifications.data.days_before` on the birthday push; the feed's contents (11).
- **Build notes, set 8 (You):** Sign out's words without Apple (23); the owner's sheet (24); Delete account's order, photo first (25); Settings with choices that can't be read, and offline (26); the Google Calendar caption (31).
- **Design system, from Sprint 11:**
  - no board draws the owner's "transfer first" sheet (24), the problem toasts (35), or Edit's saving state;
  - `MvpYou` draws the top bar's avatar plum, where the build uses your colour from the join order (19);
  - `MvpCalFeed`'s inline "Make a new link" against a 44-point reach (33);
  - an unpicked reminder tile keeps room for its tick (28);
  - a setting row's second line shrinks a too-wide word (21).

- **Sprint plan, Sprint 10 (Sprint 10's note):**
  - the ten decisions made before the build (1 to 10);
  - Nudge in a list opens Owed to you (50);
  - Add expense in the event's More menu (44);
  - Home's Balances shows up to three rows (41).
- **Spec, data model (Sprint 10):** `app_config` gains `expense_amount_max_cents`, `expense_note_max_length`, `pay_link_max_length`; the notification kinds `expense_new`, `balance_paid`, `balance_nudge`; a payer left out of the split charges the leftover cents to nobody (13).
- **Build notes, set 1:** Pay links is setup's step 2 of 3 for everyone until invite links (Sprint 13).
- **Build notes, set 7:** change mode and Delete (24); the pay links sheet asked once per phone (27); "All square" only when nothing is owed either way (31); the captions by the links given (34).
- **Design system, from Sprint 10:**
  - no board draws the payer's Expense screen before anyone pays (21), change mode (24), Settle up's nothing-left state (33), a past event's unpaid costs (46), or the member profile offline;
  - `MvpInbox`'s nudge row names an event a nudge doesn't have;
  - `MvpMoney` mixes link and non-link Activity rows; the ListRow README's one-line rule against Settle up's wrapping rows (39);
  - Motion 16's plain-ease fade has no curve token;
  - the sheets' close buttons, which the boards leave off (28).

- **Sprint plan, Sprint 8, and build notes set 6 (Caleb, Dec 2):** birthdays in the next 30 days show on the Events tab's Upcoming, and Home's birthday row shows only within 30 days. Crew keeps the next three.
- **Sprint plan, Sprint 9 (Sprint 9's note):**
  - the five decisions made before the build (1 to 5): a cancel deletes and leaves one grey line, one bell row per chat, `connectivity_plus` and the saved waiting messages, chat on polls, the 15-minute clear and the 1,000-character cap;
  - a muted chat keeps its bell row (8);
  - a chat push opens on Home (11).
- **Spec, data model (Sprint 9):**
  - `event_messages.data` for a grey line's snapshot (6);
  - `reports.message_id` references `event_messages`, set null on delete;
  - `app_config` gains `chat_message_max_length` and `chat_keep_days`;
  - the notification kind `chat_message`;
  - the clear runs every 15 minutes, not nightly (5).
- **Build notes, set 5:**
  - a cancelled chat reads without a message box (15);
  - runs within 5 minutes (16);
  - the New line's rule (18);
  - only waiting messages go when the phone is back, and failed ones wait for a tap (20).
- **Design system, from Sprint 9:**
  - the grey lines' words beyond "moved the time", and the day in it (12);
  - no board draws a cancelled chat (15), the past event before its clear (25), the Chat card on a poll (26), or the countdown's today form (13);
  - the phone's own menu against the drawn bubble, with Delete not red (24);
  - Motion 21's avatar pop and its plain ease (27, and the note's "left out");
  - the Delete and Report boards have no close button (28);
  - the chat icons at 12, 14, 16 and 20 have no size token.

- **Sprint plan, Sprint 8 (Sprint 8's note):**
  - the four decisions made before the build (1 to 4): Report's sheet then toast, the push at 09:00 local, live removal, `image_picker` and a private bucket;
  - removing someone ends the invite code (5);
  - Group settings opens from Crew's sliders button (10);
  - Home's birthday row is extra to Coming up's two, and shows only with something coming up (11);
  - the birthday push and its row open Crew (12);
  - reports are resolved in the dashboard, and a message's report waits for chat (15).
- **Spec, data model (Sprint 8):** `reports.resolution`; `profiles.birthday_reminders`; `groups.photo_url` holds a storage path; the `group-photos` bucket; the notification kind `birthday`.
- **Build notes, set 6:** the blocked menu shows Report only (14); your own row opens nothing until Sprint 11 (7); the birthday strip's sunny tile and ties (17).
- **Design system, from Sprint 8:**
  - `MvpMemberBlock`'s last sentence: the build says "You can unblock from Jordan's profile any time.", pointing at `MvpMemberBlocked`'s banner, not the menu (Caleb, Dec 1);
  - EmptyState, ListRow and Sheet READMEs: a word wider than its line shrinks the title rather than break (Caleb, Dec 1);
  - Group settings' working state: "Removing" on Remove, the loader in place of a row's chevron (19);
  - `MvpManageRemove` and `MvpManageLeave` mention chats and money, which don't exist yet (6);
  - `MvpCrewInviteNew`'s inline link, against a 44-point reach (18);
  - no board draws the Report sheet, the rename sheet, the Transfer button before a pick, or the banner's fold (8, 14);
  - the Block and Make a new code sheets have no close button on their boards (21).

- **Sprint plan, Sprint 7 (Sprint 7's note):**
  - the host starts Can on every day and can change their votes (decision 1);
  - polls lead Upcoming and Coming up, never Up next (2, 20);
  - Cancel only on a poll's More (3);
  - a poll whose days have passed stays open, and Pick shows on days still to come (4, 8);
  - "Asked 2 days ago" counts from the poll's sending (5);
  - a cancelled poll is in no list (11).
- **Spec, data model (Sprint 7):** `app_config` gains `poll_min_days`; `nudges.kind` already had `poll`; the notification kinds `poll_new`, `poll_nudge`, `poll_picked`.
- **Design system, from Sprint 7:**
  - no board draws the host voting (decision 1), a cancelled poll, or the poll card's state after a vote (19);
  - the poll card's "Picking a day" is the details line, not a chip (19);
  - the grid's names shrink together at large text (22);
  - `MvpPollPick` has no close button (27);
  - the sheet's 20-point icons, the grid's tick and cross, and the 16-point chevron have no size token (26).

- **Sprint plan, Sprint 6 (Sprint 6's note):**
  - the six decisions made before the build (1 to 6): `permission_handler`, who gets reminders, day-only reminders, push words in the strings file, asked once per phone, up to the send;
  - who each push goes to (7);
  - nudges per person, kind and event, with a Secret Santa kind (9).
- **Spec, data model:** `nudges.kind` gains `santa`; `notifications.data`'s fields (decision 7 and the note's schema section).
- **Build notes, set 8:** "moved" rows give the day and time; reminder rows' calendar tile; only the first Reply coral (19).
- **Build notes, set 1:** Not now is final until Settings (14).
- **Design system, from Sprint 6:**
  - Motion 9's banner: the Rounds mark for the face, `radius-md`, the lift's length (18);
  - the dots' sizes, and the pop's timing (21);
  - Motion 12's Nudge plane on `durationSlow` (22);
  - Button README: a one-word label shrinks to fit (23);
  - no board draws a reminder row, the Nudged guest row, or Notifications' error state.

- **Sprint plan, Sprint 5 (Sprint 5's note):**
  - how a series works and what a cancel does to one (decisions 1 and 2);
  - cancel refused after the draw (3);
  - Cancel in both More and Edit (9);
  - past means the day is over (8);
  - Add to calendar through the phone's own screen (10);
  - Do it again's fill (11 and 26).
- **Build notes, set 3:**
  - the cancel words wait for pushes, chat and the bring list (5, 15);
  - start time only (6);
  - iPhone's maps sheet and Android's long-press copy (7, 24);
  - Coming up shows 2 (20).
- **Design system, from Sprint 5:**
  - Chip README: your answer's chip can be tapped (25);
  - Motion 5's chip pop scales the pill, not the words (29);
  - Motion 19's stepper starts at 1 (13);
  - `MvpEditCancel` has no close button (16);
  - the Repeats tile's tick room (28);
  - no board draws a member's More menu, a cancelled Up next, a cancelled past event or an empty Past (17 to 19, 23).
- **Spec, data model (Sprint 4, decision 19):** add `invite_code_attempts`, as the repo's copy now has it.
- **Sprint plan, Sprint 4 (Sprint 4's note):**
  - the words say "code" until Sprint 13 (decision 1);
  - Apple and Google are groundwork with no buttons, and Google sign-in is new to the plan (decision 2);
  - no Terms line (decision 4);
  - the guess limit (decisions 5, 15, 16);
  - a lapsed session shows `MvpSysSignedOut` (decision 6);
  - code timing (decision 7);
  - the reviewer's password path (decision 10);
  - Sign out in development builds only until Sprint 11 (decision 18).
- **Sprint plan, Sprint 13:** bring back the boards' link words, and add Google beside Apple if wanted. That needs a board.
- **Build notes, set 1:** the code-only words, and a resend inside the minute counting down (decision 20).
- **Design system, from Sprint 4:**
  - Motion 4's code boxes close their gaps at the smallest widths (decision 21);
  - the Welcome mark (168) has no size token;
  - `MvpSysSignedOut` links Log in, but the build goes to Welcome (decision 23);
  - Motion 4 draws a push after a right code, but the build fades into setup (decision 24);
  - `MvpLogin`'s field is drawn unfocused, but the build focuses it.

- **Sprint plan, Sprint 3 (Sprint 3's note):** the host answers and keeps a wish list below setup (decision 8); no Nudge until pushes (decision 9); everything locks at the draw, the gift limit included (decisions 1, 12); a leaver keeps their pair (decision 5).
- **Build notes, set 9:** the gift limit typed in place (decision 15); a third pick replaces the first (decision 16); your wish list after the draw is its own screen (decision 17); a late answer says names were just drawn (decision 25).
- **Design system, from Sprint 3:**
  - `MvpSantaHost`'s gift-limit chevron, against a limit typed in place.
  - Motion 8's board is older than its screens (hex colours, a coral back face); the build follows `MvpSantaMatch` and `MvpSantaRevealed` for the look.
  - Motion 24's linear turn has no token (decision 21).
  - The RSVP's tick: `MvpSantaEvent` against `MvpEvent` (decision 24).
  - Avatar README: a plum face on a plum ground needs a ring (decision 23).
  - Tile README: the remove badge is `raised` in the README, `fill` on `MvpSantaIn`; the link icon (14) and remove cross (12) have no size token.
  - `MvpSantaDraw` has no close button (decision 22).

- **Design system:**
  - The icon approach: board SVGs, drawn with `flutter_svg`.
  - Waits that aren't motion are allowed, like the toast lifetimes: the 300 ms before a skeleton, Copy's 1.6 s reset and the 10 s give-up (decision 30).
  - Picture-size tokens for the empty and error states.
  - At the largest text, what doesn't fit gives way rather than break a word: a row's end part goes under its words, a one-word title shrinks to fit (decision 28 and the sprint note's choices within the rules).
- **Sheet component:**
  - Scrim only.
  - A close button on every sheet; the `MvpSettingsSignOut` board has none.
  - The preview's padding should match the screen boards (`space-6` and `space-4`).
  - The README's motion (ease-settle) should match Motion 10.
- **Toast component:**
  - The README's motion (ease-pop, 300 ms) should match Motion 12.
  - Motion 12's Undo label is coral; the README says `on-plum`.
  - Motion 23's toast arrives on Settle (decision 18), so the README should name the two entrances.
- **Loading README:** the pull-down loader is labelled "Refreshing", as the motion boards have it.
- **Button README:** "width does not change while loading" holds for a button that can load. A button that never loads is its label and padding, as the boards draw Invite, Invite more and Start. A working button's loader goes over its label once a word won't fit beside it.
- **EmptyState README:** its spacing against `MvpCrewSolo`'s (the open question above).
- **Motion 11's text field** scales the label. The build crossfades it instead.
- **Sprint plan, Sprint 1:**
  - Invite to group is a pushed screen, not a sheet.
  - Codes are 6 characters.
  - Two step dots in December.
  - Join's field label is "Invite code" until the invite link comes.
- **Screen build notes, set 1:** Join has no back arrow on a cold start (decision 17).
- **Sprint plan, Sprint 2 (Sprint 2's note):** an event has a start time only (decision 1); Secret Santa's switch is a `secret_santa` row from Sprint 2 (decision 2); Sprint 2's columns only (decision 3); no Upcoming | Past switch until Sprint 5 (decision 8); Cancel asks first (decision 22); the phone picks the event's id (decision 23); `animations` dropped for a token-built Motion 14 (decisions 13, 26).
- **Build notes, set 2:** Up next with nobody going puts the chip beside the title (decision 34); Up next shows at most three faces, as `MvpHome` draws it.
- **Design system, from Sprint 2:**
  - DateTile README: "the top of an event" against `MvpEvent`, which has no tile (decision 25).
  - TextField README: one line, against Note to guests of several lines (decision 29).
  - ListRow README: the one- and two-line caps, against settings rows wrapping in full (decision 30).
  - Chip README: the check on Going, which the Events cards' board leaves off.
  - Avatar README: four faces, against Up next's three and Who's coming's five.
  - Toast README: a problem toast with no Retry, for what can't be retried.
  - Motion: every Reduce Motion crossfade keeps its `duration-fast` with the phone's setting on (decision 24); the wheels rise like a sheet.
- **Sprint plan, Sprint 2, and the build notes (decision 31):** on iPhone, dates are picked on one month, day and year wheel and times on an hour, minute and AM/PM wheel, for the event's day and time and, from Sprint 2, Your profile's birthday. The wheels' text stops growing at the larger sizes. Decisions 5 and 23, Month from a list and Day and Year typed, now hold on Android only.
