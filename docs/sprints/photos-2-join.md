# Photos 2 · The Join

The Join of `photos-2`, from the approved plan `docs/sprints/photos-plan.md` with its Amendment 1 (approved by Caleb on Dec 27, 2026). Branch `photos-2/more`, one pull request into `dev`: "Photos 2 · More from the photos". Dec 28, 2026.

The close folds this note and the parts' notes into the piece's own note.

## What was joined

- The groundwork `photos-2/more` (`ccbf898`), Part A `photos-2/chat-ask` (`3b04654`), Part B `photos-2/collage` (`ba0a6d0`) and Part C `photos-2/cover` (`7b56b166`), with `dev` merged in up to pull request 204 (hidden Rounds+, search and its close, the Rounds+ groundwork, Apple's store and its lines on leaving, the nudge voices, the split's notice and the group themes).
- The migrations go in this order: `20261228011000_photo_ask.sql`, `20261228021000_free_event_covers.sql`, `20261228030000_free_covers_out_of_album.sql`, and the Join's own `20261228040000_photo_ask_and_pass_split_kinds.sql`. Only the first one's name changed here: it was `20261227230000_photo_ask.sql`, and pull request 197's migration is in `dev` with that same timestamp. Pull requests 196 and 199 have the next two, so it comes after them. Nothing inside the file changed, and it has run on no shared database.
- Each part's note is as the part wrote it, but for that file's name in Part A's: `photos-2-part-g.md`, `photos-2-part-a.md`, `photos-2-part-b.md` and `photos-2-part-c.md`.

Where two of them had changed the same lines, both sides are kept:

| File | What was kept |
| --- | --- |
| `lib/core/widgets/icons/app_icons.dart` | Search's, Rounds+'s and this piece's icons |
| `lib/l10n/app_en.arb`, `lib/l10n/generated/` | `dev`'s words, then A's, B's and C's blocks. The Rounds+ words that `hidden-1` took out stay out. The generated files are made again |
| `lib/features/chat/chat_body.dart` | Search's opening on a found message, with A's days for the event's chat |
| `lib/features/events/events_screen.dart` | Search's row, with C's covers |
| `test/features/chat/crew_chat_copy_limits_test.dart` | A's wording of the test |

`lib/features/photos/event/event_photos_page.dart` merged by itself: B's Collage button, and C's "Cover" mark on a tile. Part B's note says two boards draw a Cover button beside Add. They draw the mark on the tile, not a button, so nothing is missing.

These merged with `dev`'s newest work the same way: `docs/names.json` (this piece's functions and the nudge voices') and `docs/spec/v1-feature-spec.md` (the `event_photos` row Caleb said yes to, beside the new `group_nudge_voices` and `group_themes` rows), and `send-push`, where the ask for photos and the split of the pass each have their words, their switch and their own version gate. The themes and this piece both added to `design/INDEX.md`, `design/index.json`, `docs/built-boards.json` and `test/board_shots/board_shots.dart`: every line of both is there.

## What the Join built

- **Board shots and goldens for 39 screens,** light and dark: `test/board_shots/photos_2_ask_shots.dart` (3), `photos_2_collage_shots.dart` (7), `photos_2_cover_shots.dart` (20) and `photos_2_cover_tabs_shots.dart` (9). They are in `docs/built-boards.json` under `photos-2`, not yet shipped.
- **The goldens this piece changes on purpose,** made again. See "Look changes".

Six boards have no shot: V2CoverPhone, V2PhotosPush and V2CollageShare are the phone's own screens, V2CoverFits and V2CollageSizes are sheets of sizes, and V2FreePastCoverLocked isn't built (C1).

Nothing else in `lib/` or `supabase/` was changed but to join the parts and to rename the one migration.

- **One small migration,** `20261228040000_photo_ask_and_pass_split_kinds.sql`. Pull request 196's migration and Part A's each wrote the whole list of notification kinds with only its own added, so the later one took the other's out, and Git showed no conflict. This one writes the list with both.

## Decided

A1 to A13, B1 to B10, C3 to C17 and G4 are in the parts' notes and still wait on Caleb. These are the Join's own, all about how the pictures are taken, so none changes the app:

- **J1: the past event the photo shots draw is in a group with Rounds+ in full.** Before, it had the photos of one and the chat limits of a free group. So two older goldens now say the chat was cleared 30 days after the event, as a group with Rounds+ sees it.
- **J2: the four finished-collage shots use the app's display font,** as the "Rounds" mark on the picture is drawn in it.
- **J3: in the shots, each picture's link counts as its own picture,** as on a phone. The test's three sample pictures stand for many photos, and a cover drawn from its small and its full picture would otherwise be the same one twice.
- **J4: the form's shots are scrolled to the Event cover row,** where their boards show it.

## Look changes

Added: 78 goldens, light and dark, for the 39 boards.

Changed, 54 goldens: 27 boards, light and dark.

| Boards | What changed |
| --- | --- |
| MvpCreate, MvpCreateEmpty, MvpCreateRepeats, MvpCreateRepeatsCustom, MvpCreateWhere, MvpEdit, MvpEditCancel, V2CircleCreate, V2CostCreate, V2CreateFromHeadcount, V2CreateWho | The Event cover row is first under "Add to this event" |
| MvpEventMenu | Event cover in the host's More |
| V2PhotosAll, V2PhotosFew, V2PhotosFull, V2PhotosFailed, V2PhotosOffline, V2PhotosUploading, V2PhotoGone, V2PhotoRemoved, V2PhotoReported | Collage beside Add. In V2PhotosFew the count takes two lines; in V2PhotosFull and V2PhotosUploading the grid starts a few points lower |
| V2PollCardTwelve, V2PollCardTwelveOpen, V2PollCardTwelveLarge, V2SearchFoundEvent | "Chat clears 30 days after the event", where it said 7: they are in a group with Rounds+ |
| V2EventDetails, V2PhotosUploadingEvent | "The chat was cleared on Nov 16, 30 days after the event", where it said 7 (J1) |

The event menu in the four themes, light and dark (`test/goldens/themes/`, eight goldens: OceanMenu, ForestMenu, SunsetMenu, MonoMenu and their dark ones), has the Event cover row too. The other 48 theme goldens didn't change.

## Where the app differs from its boards

Left as built, for Caleb to see on the phone:

- A past event's line says "The chat was cleared on Nov 16, 30 days after the event. Here's what's kept." The board says "The photos are in Photos."
- An event on its own day says "Sat, Nov 28 · 5 PM" under its cover. V2EventCoverToday says "Today · 5 – 10 PM".
- While a cover goes up, Photos has a ring and no count. V2CoverUploading says "Photos · 1".
- On Events, a long line beside the small cover is cut short ("7 …") in the goldens' font.
- The chat's Back is the arrow alone, as the shipped chat has it.

## For the close

- **The phone steps:** four in Part A's note, eight in B's and eight in C's. None has been run on a phone.
- **The server goes first.** The app now expects `event_chat` in what `group_limits` answers and treats an answer without it as an error, so the migrations must be live before the app is.
- **The spec's "7 days" lines** for the event chat want changing, on Caleb's yes. Part A's note lists them.
- **`openEventPhotos` in `lib/features/events/event_navigation.dart`** says the chat's ask uses it. It doesn't (A10).
- **The second covers migration's comment** names the first file as it was before it was replaced. A committed migration isn't edited, so it stays.
- **`/board-shots`** once the piece ships: `shipped` and `canvas` are null for the 39.
- **On staging, if a `pass_split` row is already in `notifications`** when this merges, Part A's migration stops there: its list doesn't have that kind, and the one that adds it back runs after. No app writes one yet. Deleting those test rows clears it. Live gets them all in one release, with no such rows.
- The comment on `notifications.kind` lists `pass_split` and not `photo_ask`.

## Checks

Dec 28, 2026, with Flutter 3.50.4:

- `python3 scripts/check_all.py`: clean, with 374 built boards and nine tour stops. `flutter analyze`: no issues.
- `flutter test` on `test/core`, `test/docs`, `test/l10n`, `test/theme` and the features `chat`, `photos`, `home`, `events`, `event`, `event_form` and `search`: 3,865 passed, 6 skipped, before pull requests 196 to 200 were merged in. After each merge, the tests for what it touched passed.
- Every board shot, new and old, matches its golden (777), with `dev` in up to pull request 200. The 39 new screens were each looked at beside their boards in light, and every changed golden in light.
- With pull request 200 in: 2,788 app tests (`test/core`, `test/theme`, `test/docs`, `test/l10n` and the features `group_theme`, `event` and `events`), and all 119 database test files on a scratch Postgres. `send-push`'s 223 tests passed with 196 in; nothing there has changed since.
- GitHub ran every check on the pull request with 196 in, and all passed.
- Not run here: the rest of the Flutter suite with 200 in, which GitHub runs on the pull request, and anything on a phone or a real Supabase.
