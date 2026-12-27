# Raised limits piece 1 · The Join

The Join of `limits-1`, from the approved raised limits and search plan with amendment 1 (Caleb, Dec 27, 2026): `docs/sprints/limits-search-plan.md`. Branch `limits-1/limits`, cut from `dev` at `8297c66` (the tests ran at `b86553c`; the one merge between changes only the website), one pull request into `dev`: "Limits 1 · Rounds+ opens the limits". Dec 27, 2026.

The close folds this note into the piece's own note.

## What was joined

Parts B and C each reached `dev` through a pull request of its own before the Join started: B in 188 (any emoji) and C in 187 (polls, the wishlist, Find a date and the crew chat's lines). So the joining the plan gives the Join was done as the second of them merged:

- Pull request 187 took `dev` with Part B in it and kept both parts' blocks in `lib/l10n/app_en.arb`, `docs/built-boards.json` and `test/board_shots/board_shots.dart`, and both parts' lines in `chat_thread_controller.dart`.
- It made Part B's sixteen goldens again, so their crew chat says "Messages are kept" as Part C has it.
- `lib/l10n/generated/` was made again here with `flutter gen-l10n`: it changes nothing, so the generated strings in `dev` already hold both parts' words.

`dev` at `b86553c`, with both parts in it, passed every check on GitHub: all eight test parts, the Android build, the database and function tests.

## What the Join built

- **The locked line opens Rounds+ the way the rest of the app does.** Part C left a stand-in in `chat_body.dart`, because the app's own way (`openRoundsPlus`, from Photos piece 1) was not in `dev` when C was cut. The crew chat now calls it. Until `plus-1` builds the Buy screen it opens Group settings, as the plan says.
- **A fix found on the way (J1).** In the crew chat of a group that isn't the selected one, a tap on the locked line broke the app: in a test the screen went blank on a failed check inside Flutter. The stand-in had it, and so did `openRoundsPlus` for any screen that covers the tabs. It is hard to reach: every ordinary way into a crew chat selects its group first.
- **Tests of both parts in one crew chat** (`test/features/chat/crew_chat_limits_together_test.dart`, 5 tests). Part B's tests hold the seventh spot without the crew chat's lines, and Part C's hold the lines without the hold menu. These open one crew chat and look at both.
- **`docs/SOURCES.md` lists the Rounds · Search canvas** (J3), which Part G's note left for later.

No screen was built or changed, and no golden.

## What was left out, and why

- The plan's "Not yet", as in each part.
- **G10 is not fixed here.** Nine dark Chat boards (`DarkV2CrewChatKept`, the `DarkV2Emoji*` and `DarkV2ReactMore*` boards) name `on-mint` for the mark on a `rose` avatar where `on-rose` was meant. The two are the same color in both themes, so nothing looks wrong, and `test/theme/token_contrast_test.dart` lists the pair. The fix is on the Rounds · Chat canvas, then a fresh copy into `design/`, which is read-only here and needs Caleb's yes.
- `docs/HANDOFF.md` and the piece's own note are the close's.

## Schema changes

None.

## Decisions made along the way

All defaults, waiting on Caleb.

- **J1: from a screen that covers the tabs, another group's settings are gone to, not pushed.** `openRoundsPlus` pushed another group's settings over the page it was called from. That works inside a tab, where Photos calls it. The crew chat covers the tabs, and its Group settings are a page of the tab underneath, so the push had nowhere to land. From such a screen the app now goes to that group's settings: the chat closes, the group isn't switched to, and Back leads to Your groups. That is what already happens for the selected group, where the chat closes and Crew's Group settings open. Photos' two callers are inside a tab and behave as before. The change is ten lines in `lib/features/photos/locked/open_rounds_plus.dart`, a file of Photos piece 1, outside what the Join owns. When the Buy screen exists, this is the one place that changes.
- **J2: the crew chat reads the way to Rounds+ from the Photos folder** (`lib/features/photos/locked/open_rounds_plus.dart`), as the plan says. It is not a Photos thing any more, and belongs with the Buy screen. Moving it is left to `plus-1` B, which rewrites it.
- **J3: the Rounds · Search canvas is in `docs/SOURCES.md`.** One row. The Rounds · Photos canvas has no row either; that is left to Photos.
- **J4: no pass by the `reviewer` and no whole test suite here.** The Join built no screen. The close runs both on `dev`, as the plan gives it.

## Names added or changed

None.

## For the other parts

- **`search-1` C** owns `chat_body.dart` next. It starts from `dev` once this is merged. The Join changed one call there and removed the stand-in and one import.
- **`plus-1` B (the Buy screen):** `openRoundsPlus` is called from three places, the locked Photos page, the Photos line after Rounds+ ends, and now the crew chat's locked line, which covers the tabs. The Buy screen must open over all three.
- **Files touched outside what the Join owns:** `lib/features/photos/locked/open_rounds_plus.dart` (J1) and `docs/SOURCES.md` (J3).

## For the close

- **Part B's iPhone code has never run.** `ios/Runner/EmojiKeyboard.swift` was never compiled: a cloud thread has no Mac, and CI builds Android only. The first build for an iPhone is its first test. Phone steps 1 to 6 and 9 to 14 in `limits-1-part-b.md`.
- **A real Android phone is still owed** for the emoji picker (Caleb, Dec 27: "An emulator now, a real phone later"). Smooth scrolling is the open question: phone step 8 in `limits-1-part-b.md`.
- **G10**, above: fix `on-mint` to `on-rose` on the Chat canvas, then copy the nine boards again.
- **Part G's test name** "an event's chat never asks for a group's limits" holds only until the hold menu opens (B13). Word it so.
- `lib/features/bring/screen/bring_add_tile.dart` gives `AnimatedSize` a zero duration under Reduce Motion, which asserts when its size changes (from Part C's note).
- The crew chat on the smallest phone (320 by 568) at the largest text overflows by 63 points, as it did before this piece (from Part C's note).
- The defaults waiting on Caleb: G1 to G10, B1 to B15, C1 to C17 and J1 to J4, each in its note.
- Phone steps: each part's, and the two below.

## Known bugs and rough edges

- From another group's crew chat the locked line closes the chat (J1). There is no way back to the chat but opening it again.
- A crew chat of a group that isn't selected is rare. The Crew tab's card, a push, a bell row and the birthday card's thanks all select the group first. A push tapped before the phone has read your groups may open one without switching, which is the case J1 is for. It was not seen on a phone, only in a test.

## Done-when checks

The lines each part passed are in its note. Together, in one crew chat:

| Line | Result | How |
| --- | --- | --- |
| 4. A free group sees nothing about Rounds+ | Passed | `crew_chat_limits_together_test.dart`, "Done when 4": the crew chat with the hold menu shut and open has the six, no seventh spot, and no word about Rounds+ on the screen or for a screen reader |
| 5. Limits rise when Rounds+ starts and go back when it ends, without closing the app | Passed | "Done when 5": with the crew chat open, the top line changes to "Messages are kept" and the hold menu gains the seventh spot; both go back when it ends |
| 7. A group whose Rounds+ ended sees the grey lines, and no other group does | Passed | "Done when 7": the locked line with its day, the six and no seventh spot; an emoji given before it ended stays and can be taken back. The line's tap is tested in the selected group and in another |
| 6. A real iPhone and a real Android phone | Not run | Phone steps, Part B |
| 9. Screens match their boards | Passed in each part | No screen or golden changed here; all 606 board shots pass |

## Phone steps

Beside each part's own:

1. **The locked line.** As Sam in The Usuals, with Rounds+ ended and crew messages over a year old: open the crew chat, scroll to the top, and tap the grey line. Group settings open in the Crew tab.
2. **Both parts in one chat.** In that same crew chat, hold a message: six reactions and no seventh spot. Turn Rounds+ on from the test switch with the chat open: the top line reads "Messages are kept", the grey line folds away, and the next hold has the seventh spot.

The locked line in a group that isn't selected (J1) has no phone step: there is no sure way to get there by hand. Its test is "in another of your groups".

## Checks

On this branch, Dec 27, 2026, with CI's Flutter (stable 3.50.4):

- `python3 scripts/check_all.py`: clean (names, references, Dart, release guards, push words, 306 built boards, the tour's 9 stops).
- `flutter analyze`: no issues.
- `flutter gen-l10n`: no change.
- `flutter test` on `test/features/chat`, `photos`, `chat_poll`, `chat_plan`, `manage`, `your_groups` and `test/board_shots`: 1,665 passed, among them all 606 board shots. No golden changed.
- Not run here: the whole `flutter test` (CI runs it in eight parts) and the database tests (nothing in `supabase/` changed).
