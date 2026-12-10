# Hand-off

The one file a new chat reads first. `/handoff` rewrites it at the end of every sprint. It stays short: where things stand and what is next.

## Where things stand

- **Sprint 16.7 · Clean-up is built** (Dec 9). Caleb chose it before Sprint 17, after 1.5.0 went to App Review. Its entry is `docs/sprints/sprint-16.7-entry-draft.md`, its note `docs/sprints/sprint-16.7.md`, its phone steps `docs/sprints/sprint-16.7-phone-steps.md`. One branch, `claude/project-thread-svbq8o`, with a pull request into `dev`. It has:
  - one migration, `20261209080523_clean_up.sql`, with 16.5's lint warnings gone, a Secret Santa shuffle no seed reaches (review S-06), and the 14.5 access nits;
  - the circle name's 40-character limit, Do it again on a circle's event, the Crew skeleton's circles, the host's Secret Santa chip at the largest text, and 6-hour photo links made again on coming back (review S-04);
  - obfuscated release builds (S-07), and CI running the Edge Function tests and the seven cases;
  - PRs 40 and 41 closed unmerged (Caleb: CI no longer goes the Mac mini way).
  - `NSContactsUsageDescription` stays, against the entry's default (decision 1).
- **The plan changed on Dec 7 (Caleb): version 1.5.0 is the first build friends get.**
  - **What it carries:** version 1, Sprint 16's groups, circles (pulled forward from Sprint 24, without carpools), and the Secret Santa question.
  - **The sprints that make it:** 16.5 · Circles and 16.6 · Ready for 1.5. After that, v2 carries on from Sprint 17 in its old order, and Sprint 24 keeps only carpools.
  - **Where the entries are:** both are in `docs/sprints/v1.5-entries-draft.md`, which also covers the release steps. They aren't in the Sprint Plan on claude.ai yet (see `docs/handoff/for-source-docs.md`).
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
- **Last sprint note:** `docs/sprints/sprint-16.7.md`. The one before is `docs/sprints/sprint-16.6.md`.

## Next three tasks

1. **Sprint 16.7's pull request and phone steps** (Caleb): review and merge it into `dev`, then `docs/sprints/sprint-16.7-phone-steps.md`, with 16.6's below.
1. **Sprint 16.6's phone steps** (Caleb). PR 51 (the app), PR 52 (the release prep) and PR 62 (the removal script) were merged into `dev` on Dec 9. Steps 1 to 4, 6, 7 and 8 of `docs/sprints/sprint-16.6-phone-steps.md` use the local stack; step 5, the push icon, starts by deleting the old Flutter-icon Rounds app.
2. **Release 1.5.0 to TestFlight, then to App Review** (Caleb, Dec 9: friends test it on TestFlight, then the official build is resubmitted). In this order:
   1. Done, Dec 9: `/ship-check` and `/rls-audit` on `dev`.
   2. Done, Dec 9: "Release v1.5.0" (PR 61) from `dev` into `main`, merged with a merge commit. GitHub tagged `v1.5.0` on `127a554`; Supabase's check passed, and live lists all 19 migrations through `circles`.
   3. Not needed: live has no test people. A read-only check on Dec 9 found 7 accounts, none with the seed's ids or an `@example.test` email, and no profile with the seed's ids; they were removed before. `scripts/review/remove_test_people.sql` stays for any project that has them.
   4. Built from the tag on Dec 9 (`docs/app-store/app-store-submission.md`, section 2): 1.5.0 (1), `com.calebbyers.rounds`, Apple Distribution. Caleb uploads it with Transporter or Xcode's Organizer, then tests it on his iPhone from TestFlight (internal).
   5. Add build 1.5.0 (1) to the external TestFlight group "Friends", which already has five friends on 1.0.0 (1) through a public link. The first build of a new version there goes through Beta App Review, usually within a day.
   6. Done, Dec 9 (Caleb's go): the 1.0.0 submission was taken out of review with Cancel Submission (App Store Connect's name for Remove from Review now), the version changed to 1.5.0, build 1.0.0 (1) swapped for 1.5.0 (1), and saved. Release stays "Manually release this version", so an approval publishes nothing until Caleb presses Release; friends test on TestFlight meanwhile, and a bug they find means build 1.5.0 (2) and a resubmit.
   7. Submitted, Dec 9 (Caleb): iOS 1.5.0 to App Review and build 1.5.0 (1) to TestFlight's Beta App Review for the Friends group, both "Waiting for Review". The App Review notes were rewritten for 1.5 (groups, circles, Mute this group; "one group per account" gone). There is no "What's New" on a first version.
   8. Next: when TestFlight's review passes, friends get 1.5.0 (1) through the same public link. When App Review approves, Caleb presses Release (the version is set to release manually). A bug friends find before then means build 1.5.0 (2) and a resubmit.
   - Staging (`send-push`'s secrets on `staging-dev`, a private test-people password, `.env.staging.json`) is still wanted for later sprints' phone steps, but 1.5.0 doesn't wait on it.
3. **Sprint 17 · One-off events and guests**, once 1.5.0 is out. It loses the Secret Santa question to 16.6. Its new event-level access check takes the review's P-04 with it (the member check once per query, not per row), as 16.7's entry says.

   **Held for later:** Android.

## The rest of the hand-off

- `docs/handoff/open-questions.md`: questions earlier sprints left for Caleb.
- `docs/handoff/decisions.md`: decisions a later sprint must know that aren't in the plan yet.
- `docs/handoff/for-source-docs.md`: what to carry back to the claude.ai docs.
