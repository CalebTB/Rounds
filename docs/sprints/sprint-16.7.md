# Sprint 16.7 · Clean-up

Dates: Dec 9. Status: built, waiting on Caleb's phone steps. In progress until he marks it done.

One branch, `claude/project-thread-svbq8o`, cut from `dev` after the 1.5.0 release (PR 61). Its pull request goes into `dev`. Nothing here touches `main` or 1.5.0, which is in App Review.

It was built from `docs/sprints/sprint-16.7-entry-draft.md`, because `docs/plan/sprint-plan.md` doesn't have it. Caleb chose a clean-up sprint before Sprint 17 on Dec 9 and said yes to the entry as written, with its three defaults: photo links last 6 hours, the contacts line comes out, and PRs 40 and 41 close. The contacts line stayed in the end (decision 1).

## What was built

No board or motion is new. Every item comes from an earlier sprint note or the Dec 5 review.

**The database** (`20261209080523_clean_up.sql`)
- **The 4 lint warnings from 16.5 are gone.** The unused `event_group_id` came out of `draw_secret_santa`, `add_ss_exclusion`, `claim_slot` and `unclaim_slot`. `lock_secret_santa` is still called for its checks and its lock. `supabase db lint` finds nothing.
- **Secret Santa shuffles with `gen_random_uuid()`** in place of `random()` (review S-06). It draws from the server's strong random source, which no `setseed` reaches. Nothing else about the draw changes.
- **The access audit's two nits from 14.5:** `service_role` lost its rights on `rate_counts`, and its execute on `check_rate_on_insert` and `photo_folder_has_room`. Signed-in callers keep execute on `photo_folder_has_room`, which the storage insert policies call.

**The app**
- **The circle name field stops at 40 and counts down,** as the group name does. `circle_name_max_length` joined `NameLimits` (`circleName`), read with the other name limits.
- **Do it again on a circle's event opens New event on that circle** (`openEventAgain`, through `AppRoutes.newEventFor`), with the past event's words. A circle gone since falls back to the group, as New event for a circle already did.
- **The Crew skeleton holds the circles the tab last showed** for that group (`circleCountsProvider`, `CrewCirclesSkeleton.circles`), so a group with circles doesn't push Members down when it lands. The count is kept while the app runs, not on the phone: the first load after a launch still holds none.
- **The Secret Santa card's chip moves when it can't fit.** At the largest text on the smallest phone, "Not this year" was 2.8 pt wider than the room beside the chevron. The Chip README says chips never wrap or truncate, so the chip is untouched. When it doesn't fit, the card puts the heading and the chevron on one line and the chip on its own line under them, across the card. `AppChip.widthOf` says how wide a chip lays out, at the phone's text size and Bold Text. A new `BoldText` extension in the theme does what `Text` does with Bold Text on.
- **Photo links last 6 hours, not 7 days** (review S-04). `photoLinkLife` is one value for profile and group photos. When the app comes back to the front and its links are 3 hours old or more (`photoLinkRenewAfter`), every face and group mark gets a fresh link (`photoLinkRenewalProvider`). An image already on screen stays.

**Release and CI**
- **Release builds are obfuscated.** The build command in `docs/release/app-store-submission.md` adds `--obfuscate --split-debug-info=symbols/<version>+<build>`, and `/symbols/` is git-ignored. The doc says how to read a crash's stack with them.
- **CI runs the Edge Functions' tests**, type checked, in a new job, "Edge Function tests": `deno test` in each folder under `supabase/functions/`. Three type errors stopped them: the old one in `send-push/postgrest_store_test.ts` and two newer ones from TypeScript's typed arrays. All three are fixed. 29 `ics`, 103 `send-push` and 18 `apple-revoke` tests pass.
- **CI checks the seven test people's cases.** The database job runs `scripts/seed_cases.sh --check` after the database tests. It loads the cases on the fresh reset, checks them and rolls back.
- **PRs 40 and 41 are closed unmerged** (Caleb, Dec 9: CI no longer goes the Mac mini way). Their branches are still there.

## What was left out, and why

- **The entry's "Not yet":** the once-per-query member check (P-04, with Sprint 17), sessions that end after a long time unused (S-09, a product call), a server-side sweep of a deleted account's photos (S-05), moving the Edge Functions to the new secret key, the open poll's "JAN ?", and the Home RSVP card's one-off overflow.
- **`NSContactsUsageDescription` stays** (decision 1).
- **No strings were added.**

## Schema changes

`20261209080523_clean_up.sql`:
- `draw_secret_santa`, `add_ss_exclusion`, `claim_slot`, `unclaim_slot`: re-created from their circles definitions, with only the lines above changed. Same arguments, errors and grants.
- `rate_counts`: no grant for `service_role` (only `postgres` has one).
- `check_rate_on_insert()`, `photo_folder_has_room(text, text)`: no execute for `service_role`.

## Decisions made along the way

1. **`NSContactsUsageDescription` stays in `Info.plist`**, against the entry's default. `add_2_calendar` opens iPhone's own add-to-calendar screen. Its README asks for the line, because that screen can look in Contacts when you type a place. iOS closes an app at once if it reaches Contacts without a usage line, so taking it out could crash Add to calendar. Apple's forums have reports of EventKit's screens reaching Contacts ([1](https://developer.apple.com/forums/thread/733997), [2](https://developer.apple.com/forums/thread/7473)). The line stays until a phone shows that the screen never asks. **Caleb:** fine?
2. **The chip moves; it doesn't change.** The entry said the row "stacks the chip under the words". It turned out the chip was already alone on its line and still too wide, so it moves out from beside the chevron instead.
3. **Photo links are made again only when the app comes back,** not on a timer while it is open. A link lasts 6 hours and is renewed after 3, so it runs out on screen only if the app stays open in front for 6 hours straight. An image loaded before then stays drawn.
4. **The Crew skeleton's count is kept in memory only.** Keeping it on the phone would mean a new saved value for one skeleton.
5. **The database tests no longer seed the draw.** Four test files called `setseed` "so the draw is repeatable". They already read the pairs the draw made rather than expecting any, and they pass. Their comments now say so. `clean_up_test.sql` proves that the same seed now gives different draws.
6. **The obfuscation is in the build doc, not a script.** The entry's "Done when" named `scripts/release.py`, but that script checks a release and builds nothing.

## Names added or changed

No table or server function. In the app: `NameLimits.circleName`, `circleCountsProvider` (`CircleCounts`), `photoLinkRenewalProvider` (`PhotoLinkRenewal`), `photoLinkLife`, `photoLinkRenewAfter`, `AppChip.widthOf`, and the theme's `BoldText` extension. CI: the job `functions` ("Edge Function tests").

## Known bugs and rough edges

- **The first Crew load after a launch** still holds no circle tiles (decision 4).
- **A renewed photo link loads the photo again** from the network once, since the image is kept by its link.
- **`service_role` keeps execute on the other server functions** that check the caller, from Supabase's default grants. With no signed-in caller, each refuses with RD001. The access audit counted it a nit.

## Done-when checks

| Line | Passed? | How |
| --- | --- | --- |
| The database lint shows none of the 4 warnings, and every database test passes | Passed | `supabase db lint`: no results. `supabase test db`: 81 files, 3,296 tests, run twice |
| Draws on the same people give different pairs, and no draw breaks an exclusion | Passed | `clean_up_test.sql`: 20 draws after the same seed differ. `draw_secret_santa_test.sql`: 200 draws, no blocked pair |
| `service_role` can't read `rate_counts` | Passed | `clean_up_test.sql`, and the access audit |
| The circle name field won't take a 41st character | Passed | `circle_form_test.dart`. Phone step 1 |
| Do it again on a circle's event opens New event with the circle picked | Passed | `circle_do_it_again_test.dart`. Phone step 2 |
| At the largest text on the smallest phone, the host's Secret Santa card shows "Not this year" whole | Passed | `santa_question_test.dart`, at real widths. It failed with a 2.8 pt overflow before the fix. Phone step 3 |
| A photo still shows after the app has been open longer than a photo link lasts | Passed in tests | `photo_link_renewal_test.dart`. Phone step 4 |
| The release build command is obfuscated, and its symbols aren't committed | Passed | `docs/release/app-store-submission.md`, `.gitignore` |
| CI runs the Deno tests and `cases_test.sql`, and both pass | Passed here | All three function folders pass, and `seed_cases.sh --check` passes (22 tests). The pull request's CI is the real check |

## Checks

- `python3 scripts/check_all.py`: clean.
- `flutter analyze`: no issues.
- Flutter tests: the full suite, 5,428 passed and 25 skipped (Flutter 3.50.2 here; the generated strings file was left as committed).
- Database: 81 files, 3,296 tests; `db lint` and the security advisors are clean.
- Access audit (`rls-auditor`) on the migration: no must-fix. It found that each function lost no check, and that nothing used the revoked rights. Its nits are above.

## Where the next sprint picks up

1. Caleb's phone steps for 16.7 (`docs/sprints/sprint-16.7-phone-steps.md`), along with 16.6's.
2. Sprint 17 · One-off events and guests, with the review's P-04 folded into its new event-level access check.
3. Caleb's answer on decision 1, the contacts line.
