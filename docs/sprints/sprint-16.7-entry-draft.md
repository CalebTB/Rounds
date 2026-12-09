# Draft: Sprint 16.7 · Clean-up, for the Rounds Sprint Plan

Written Dec 9, 2026, after 1.5.0 went to App Review. Caleb chose a clean-up sprint before Sprint 17 that day, and said yes to this entry as written. It collects the rough edges and open questions that earlier sprint notes and the Dec 5 review left for later. Nothing here is a new feature, and no board or motion is new.

### Sprint 16.7 · Clean-up

Tidy what Sprints 14.5 to 16.6 left open, so Sprint 17 starts on a clean `dev`.

**Needs first:** nothing. 1.5.0 is on `main`, and this sprint works on `dev` only. A bug friends find in 1.5.0 still goes on `hotfix/<topic>`.

**Screens:** none new. Three version 1.5 screens change a little: the Secret Santa card (host, Not this year), New circle and Edit circle, and New event when it's opened from Do it again on a circle's event.

**Builds**

- **Database, in one new migration:**
  - The 4 lint warnings from 16.5 are gone: the unused `event_group_id` comes out of `draw_secret_santa`, `add_ss_exclusion`, `claim_slot` and `unclaim_slot` (16.5's rough edges).
  - Secret Santa shuffles with an order drawn from `gen_random_bytes` in place of `random()` (review S-06).
  - The access audit's two nits from 14.5: `service_role` loses its table rights on `rate_counts`, and its execute on `check_rate_on_insert` and `photo_folder_has_room`. Neither the app nor an Edge Function uses them.
- **The app:**
  - The circle name field stops at 40 characters and counts down, as the group name does: `circle_name_max_length` joins the app's name limits (16.5).
  - Do it again on a circle's event opens New event set to that circle, not the group (16.5).
  - The Crew skeleton holds as many circle tiles as the Crew tab last showed for the group while the app runs (16.5).
  - The Secret Santa card's "Not this year" chip no longer overflows at the largest text on the smallest phone. The Chip README says chips never wrap or truncate, so the chip stays as it is and the row around it stacks the chip under the words when the two don't fit (16.6).
  - Photo links last hours, not a week, and are made again when the app comes back (review S-04).
- **Release and CI:**
  - Release builds are obfuscated, with their symbols kept beside the build and out of the repo: `--obfuscate --split-debug-info` in the build command (review S-07).
  - The old type error in `send-push/postgrest_store_test.ts` is fixed, and CI runs the Deno tests for `ics` and `send-push` (16.5, review housekeeping).
  - CI resets the database, loads the seven cases and runs `cases_test.sql` (Sprint 16's question).

**Tables:** none new.

**Motions:** none.

**Not yet:**
- The once-per-query member check (review P-04) goes with Sprint 17, which rewrites every event's access rule anyway.
- Sessions that end after a month or two without use (review S-09): it means signing in again by email, so it's a product call.
- A server-side sweep of a deleted account's photo files (review S-05).
- Moving the Edge Functions from the service role key to the new secret key.
- The open poll's place under This week ("JAN ?") and the Home RSVP card's one-off 4.7 pt overflow, which no test reproduces yet.

**Done when**

- The database lint shows none of the 4 warnings, and every database test passes.
- Draws on the same people give different pairs, and no draw breaks an exclusion (the existing draw tests).
- `service_role` can't read `rate_counts`.
- The circle name field won't take a 41st character.
- Do it again on a circle's event opens New event with the circle picked.
- At the largest text on the smallest phone, the host's Secret Santa card shows "Not this year" whole.
- A photo still shows after the app has been open longer than a photo link lasts.
- The release build command in `docs/release/app-store-submission.md` is obfuscated, and its symbols folder is git-ignored.
- CI runs the Deno tests and `cases_test.sql`, and both pass.

**Yours to decide**

- Photo link life: I assumed 6 hours.
- `NSContactsUsageDescription` is still in `Info.plist` with no feature behind it (Sprint 5's question). I assumed it comes out in this sprint, since nothing asks for contacts. **Changed while building:** it stays. iPhone's own add-to-calendar screen, which `add_2_calendar` opens, can look in Contacts when you type a place, and iOS closes an app that reaches Contacts without the line. See the sprint note, decision 1.
- PRs 40 and 41 (CI on the Mac mini, open since Dec 6): closed unmerged on Dec 9 (Caleb: CI no longer goes that way).
