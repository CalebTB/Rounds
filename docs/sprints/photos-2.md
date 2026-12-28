# Photos piece 2 · More from the photos

Dates: Dec 27 and 28, 2026. Status: built and merged into `dev`; waiting on Caleb's phone steps. A piece has no sprint tag. Its paid parts belong to Rounds+, its covers are for every group, and it all ships with 2.0.

Plan: `docs/sprints/photos-plan.md`, piece `photos-2`, approved by Caleb on Dec 25, 2026 (2:48 PM Central), with Amendment 1, approved on Dec 27 (4:13 PM). The boards on the Rounds · Photos canvas were approved on Dec 25 (4:30 PM). A groundwork part, three parts and a Join, all carried into `dev` by [PR 203](https://github.com/CalebTB/Rounds/pull/203), merged Dec 28, 11:52 AM Central:

- Part G · Groundwork: [`photos-2-part-g.md`](photos-2-part-g.md) (`photos-2/more`)
- Part A · The ask in the event chat, and the month: [`photos-2-part-a.md`](photos-2-part-a.md) (`photos-2/chat-ask`)
- Part B · The collage: [`photos-2-part-b.md`](photos-2-part-b.md) (`photos-2/collage`)
- Part C · The event cover: [`photos-2-part-c.md`](photos-2-part-c.md) (`photos-2/cover`)
- The Join, which merged them and made the board shots: [`photos-2-join.md`](photos-2-join.md) (`photos-2/more`)

The close is on `photos-2/close`; phone steps in [`photos-2-phone-steps.md`](photos-2-phone-steps.md). Nothing has been run on a phone. The covers, the ask and the 30 days have been run through the app's own code against a real local Supabase.

## What was built

Boards: 45 on the Rounds · Photos canvas, in `design/` with their dark twins, and Motions 57, 58, 59, 61 and 62. 39 are built screens with goldens, light and dark, listed in `docs/built-boards.json` under `photos-2`. The other six have no shot: `V2CoverPhone`, `V2PhotosPush` and `V2CollageShare` are the phone's own screens, `V2CoverFits` and `V2CollageSizes` are sheets of sizes, and `V2FreePastCoverLocked` isn't built (C1).

**The ask** (Part A; `V2ChatPhotoAsk`, `V2ChatPhotoCount`; Motion 57), in `lib/features/photos/ask/`: at 10 AM the day after an event at least two people went to, its chat posts one card asking for photos, with Add photos. Photos added there go on the event, never into the chat, and the card turns into a count with the newest four. The people who were Going get one push.

**A month for the event chat** (Part A; `V2ChatClearsSoon`): in a group with Rounds+ an event's chat clears 30 days after the event, 7 in a free one. Three days before, a last card says so. The photos stay.

**The collage** (Part B; the `V2Collage…` boards; Motion 58), in `lib/features/photos/collage/`: on a past event, pick up to six photos, choose one of three layouts, and share one picture (1,440 by 1,800) with the event's name, its date and the Rounds mark.

**The event cover** (Part C; the `V2EventCover…`, `V2Cover…`, `V2Home…` and `V2Events…` boards; Motions 59, 61 and 62), in `lib/features/photos/cover/`: one picture the host picks as the face of an event, free for every group. It shows on Home, on Events and across the top of the event, and is picked from the host's More, the new and edit event forms, or an open photo's menu. A free group has one picture on an event, which a new one replaces. With Rounds+ the cover is one of the event's photos.

**From the close,** each with a test that fails without it:

- **Home and Events no longer wait for ever for covers** (Z1). They waited until the covers were read or refused, so an answer that never came ended in Try again, and trying again couldn't help. Now they wait three seconds, then show without covers, which appear if they come.
- **A group whose Rounds+ ended isn't offered Make a collage** (Z2). Its past event's More still had it, though the Photos page doesn't.
- **The cover picker follows the event's photos** (Z3). A photo removed on another phone leaves the grid, and if it was the picked one the pick goes back to the cover the event had.
- **A guest from outside the group isn't asked for photos they can't add** (Z5). They got the push, the row in Notifications and the card's Add photos. On the server the ask now goes to members of the event's group alone; in the app the card isn't shown to a guest. A guest still counts toward the two people going, and still sees when the chat clears.
- **The spec says 30 days** for a Rounds+ group's event chat in the six lines that said 7 (Caleb's yes on a card, Dec 28, 11:59 AM Central). A hook blocks edits under `docs/spec/`, so a script made them.
- `openEventPhotos`' comment said the chat's ask uses it, which it can't (A10).

## What was left out, and why

- **Covers on one-offs:** they wait for boards (Decided 15).
- **Anything that tells a free group about Rounds+** (Decided 16): the ask, the month, the collage and Last weekend simply aren't there.
- **Placing a cover by hand:** it fills every space from its middle (Caleb, Dec 25).
- **Board shots as screenshots** (`/board-shots`): once the piece ships. `shipped` and `canvas` are null for the 39.
- **The app differs from its boards** in five small ways listed in `photos-2-join.md`, left for Caleb to see on a phone.

## Schema changes

In this order:

1. `20261228011000_photo_ask.sql`: five `app_config` keys (`plus_chat_keep_days` 30, `photos_ask_hour` 10, `photos_ask_min_going` 2, `photos_last_call_days` 3, `photo_ask_min_app_version` 2.0.0), two system lines in `event_messages`, the notification kind `photo_ask`, the functions `event_chat_keep_days` and `post_photo_asks` (cron, every 15 minutes), and `clear_old_chats` and `group_limits` made again.
2. `20261228021000_free_event_covers.sql`: `event_photos` gains `free` and `for_cover`; `start_event_photo`, `finish_event_photo` and `set_event_cover` know a free group's one picture.
3. `20261228030000_free_covers_out_of_album.sql`: `photo_album` leaves a free cover out while the group has no Rounds+.
4. `20261228040000_photo_ask_and_pass_split_kinds.sql`: the list of notification kinds with both `photo_ask` and `pass_split`. **A later migration that adds a kind starts from this list.**
5. `20261228200000_photo_ask_members_only.sql` (the close): `post_photo_asks` tells only members of the event's group.

The first four reached staging with the merge; the fifth does when the close's pull request merges. None is on live: that waits for the 2.0 release, **where the server goes before the app,** because the app treats a `group_limits` answer without `event_chat` as an error.

## Decisions made along the way

Every part's decisions keep their numbers in its note: G1 to G4, A1 to A13, B1 to B10, C1 to C17 and J1 to J4. G1 to G3 and C1 are Caleb's, C2 the coordinator's; the rest are defaults waiting on Caleb. The ones a person sees are gathered in `docs/handoff/open-questions.md`, the ones a later piece must build on in `docs/handoff/decisions.md`.

Caleb's own calls while it was built: the boards copied into `design/` (Dec 27, 2:46 PM), Amendment 1 (Dec 27, 4:13 PM), the `event_photos` row in the spec (Dec 27), swapping the one committed, never pushed covers migration for a corrected file (Dec 28, 10:31 AM), and the spec's 30 days (Dec 28, 11:59 AM).

The close's, all defaults:

- **Z1: three seconds** is how long Home and Events wait for covers (`LoadingTiming.coversFor`). A cover that comes later makes its card grow, which C9 set out to avoid, but only on a connection that slow.
- **Z2: Make a collage is there when the person could add a photo and there is one,** the same rule as the Photos page's button (B1).
- **Z3: a picked photo that goes falls back to the cover the event had,** not to No cover, so Done never takes a cover off by surprise.
- **Z4: nothing changed on Events for photo counts after Rounds+ ends while the app is away.** The review thought they stayed. A test shows they go, because Home reads them again for both; the test stays.
- **Z5: a guest isn't asked,** rather than given a way to add. Decided 6 keeps an event's photos to the group.

## Names added or changed

In `docs/names.json`: the functions `event_chat_keep_days` and `post_photo_asks`, and the notification kind `photo_ask`. Nothing was renamed.

## Known bugs and rough edges

From the parts, still true:

- The collage holds all six photos at full size, about 75 MB while it is open. Not yet seen on an old phone (Part B).
- If a photo's file is gone while the event still lists it, the collage can't be made and the toast says to check the connection (Part B).
- On the edit form, a cover that didn't upload leaves the row saying Add, with Remove cover in its menu (Part C).
- Nothing sets the color of the phone's clock over a cover (Part C).

From the close:

- **A guest from outside the group reads "7 days"** in a Rounds+ group's event chat, which is kept 30: `group_limits` answers members only. After day 7 their phone can say the chat was cleared while it is still there. It needs an answer from the server for guests.
- **A photo added from the chat's card that fails says so only on the event's Photos page,** as in `photos-1`. No board draws it in the chat.
- From the access audit, all low and none a leak: a host can finish a cover on an event cancelled meanwhile; a photo started with Rounds+ can be finished within a day of it ending, on purpose; a free group's host can leave up to 20 unfinished cover uploads on one event, which nobody can see, until the daily clear; and sending `for_cover` as null gives a raw database error instead of a named one.
- `chat_thread_controller.dart` and `chat_body.dart` are both near the 1,000-line limit. Whatever next adds to the chat splits them first.

## Done-when checks

"Passed" means in tests. No line has been run on a phone.

1. **The ask posts once per event and only in Rounds+ groups.** Passed: `photo_ask_test.sql` (free, lapsed and one-off events get none; a unique index holds the "once"), and through the app's own code on a real local server. **Not run:** the push arriving at 10 AM (phone step 3).
2. **The chat clears on day 30 and the photos remain.** Passed: `photo_ask_test.sql`, `past_event_chat_test.dart`, `chat_copy_clearing_test.dart`. **Not run:** staging's own clock (phone step 4).
3. **A collage of one to six photos looks right in each layout.** Passed: `collage_writer_test.dart` makes the real file for all 18. **Not run:** how sharp it is once sent (phone step 5).
4. **A cover shows wherever its board draws it.** Passed: `test/features/photos/cover/`, and the goldens of the 39 screens. **Not run:** phone steps 1 and 2.
5. **Removing the cover photo clears the cover.** Passed: in the database tests, in the app's, and against a real Storage. **Not run:** phone step 2.

## Checks at the close

On `dev` at `fc5f0f8`, with PR 203 in, Dec 28, 2026:

- `python3 scripts/check_all.py`: clean. `python3 scripts/selftest.py`: 178 of 178. `flutter analyze`: no issues.
- GitHub's run on that commit: every check green, the whole `flutter test` in its eight parts, the Android build, the Edge Function tests, "Migrations and access tests" and the Supabase check.
- The database tests on a real local Supabase: 119 files, 6,258 checks, all passed. `supabase db lint` warns of nothing in this piece's functions.
- The access audit (`rls-auditor`), on a real local database, as each kind of person: no leak and nothing serious; one medium note, fixed (Z5), and the low ones above. Not covered: two people finishing a cover at the same moment, a deleted account's cover.
- The review (`reviewer`) against the plan: two must-fixes (Z1, Z2) and one should-fix (Z3), all fixed here.
- All 39 screens beside their dark boards, by eye, which the Join had done only in light: no wrong color. The differences are the ones it lists, and sample content.

On `photos-2/close`, with `dev` in up to pull request 205:

- `check_all.py` and `flutter analyze`: clean.
- The database tests with the new migration: 119 files, 6,261 checks, all passed.
- `test/local_stack/event_covers_local_stack_test.dart` (new, tag `local_stack`): all 7 passed, from a freshly reset database. It drives the app's own code: a free group's cover goes up, is replaced and taken off, and the old files stop opening; a second phone hears it; someone in no group gets nothing; the ask is posted once; the chat is kept 30 days.
- The app's tests for what changed: GitHub runs the whole suite on the pull request.

**Not run:** anything on a phone, a real push, and `clear-photos` deleting files from a real bucket.

**The tour.** No stop changes: Home's three anchors are still round the controls they were round.

## Where the next piece picks up

This is the last piece of the photos plan. What is left is Caleb's phone steps, his yes or no to the defaults, and at release `/board-shots` for the 39 boards, `photo_ask_min_app_version` checked against the version that ships, and the privacy answers `photos-1` already lists.
