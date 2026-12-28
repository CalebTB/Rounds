# Rounds+ piece 2 · Part A2 · Nudge voices: the row, the picker and the bell

Built Dec 28, 2026 on `plus-2/nudge-voices`, from `docs/sprints/plus-plan.md` with amendment 2 (approved by Caleb, Dec 27, 2026), Part A2. Cut from `dev` at `29319aa3`, with `plus-3` N (pull request 196), the themes (199), Search's close (200), and `plus-1` S (202) and D (204) merged in. Pull request into `dev`: "Plus 2 · Part A2: nudge voices".

The close folds this note into the piece's own note. Part A1 (`docs/sprints/plus-2-part-a1.md`) is the server half.

## What was built

- **The Nudge voice row** in the owner's Group settings, right under Nudges (`V2NudgeVoiceRow`): "How nudges sound." and the voice's name. Only the owner of a group with Rounds+ has it. It opens and folds away by itself as Rounds+ starts and ends (`Unfold`). A free group's voice is never asked for.
- **The page** (`V2NudgeVoice`, `V2NudgeVoicePlayful`, `V2NudgeVoiceDry`): three sample nudges from the owner about Game night (an answer, a share, something to bring) over the three voices. A tap picks and saves at once.
- **A pick that couldn't be saved** (`V2NudgeVoiceFailed`): the check and the samples go back, and a toast says "Couldn’t change the voice. Try again."
- **Motion 69:** the check pops in, and the samples change their words one after another, `durationStagger` apart. A sample always has room for its longest words, so it never changes size. With Reduce Motion on, one fade.
- **The bell:** a nudge sent in Playful or Dry reads as Decided 26 has it: "Game night · Sam is saving you a spot. Are you in?" It uses the push's own strings, so the two can't drift apart. A Standard nudge reads exactly as before.

Files outside the ones this part owns:

| File | The change |
| --- | --- |
| `lib/features/manage/manage_owner_body.dart` | One line after `ManageNudgesRow`, its import, and the row's name in the doc comment |
| `lib/core/theme/theme.dart` | Exports `nudge_voice_amounts.dart` |
| `test/support/app_harness.dart`, `test/board_shots/board_world.dart` | A `nudgeVoices` fake, Standard unless a test says otherwise |
| `test/board_shots/board_shots.dart` | The five new shots |
| `test/core/navigation/plus_routes_test.dart` | Its group now has Rounds+: Nudge voice no longer stays open in a group without it |

## What was left out, and why

- **`V2NudgeVoicePushPlayful` and `V2NudgeVoicePushDry`:** the phone draws a push. A1 sends its words.
- **The rest of `V2NudgeVoiceRow`:** the Rounds+ row is `plus-1` C's, and Album shows once a group has photos.

## Schema changes

None. It calls A1's `nudge_voice` and `set_nudge_voice`.

## Decisions made along the way

All defaults, waiting on Caleb.

- **A2-1: the toast has Retry,** as every "couldn't save" toast in the app does. The board shows the words alone.
- **A2-2: the page closes by itself** if Rounds+ ends or someone else becomes the owner while it is open, back to Group settings, as the theme picker does.
- **A2-3: the last tap wins.** Tapping through the voices quickly saves one at a time and ends on the last one tapped.
- **A2-4: the row waits for the voice,** so its name never changes under the eye. If the voice can't be read, the row still comes, with no name, and the page offers another try.
- **A2-5: a nudge about money owed is its sentence alone in the bell,** "You owe Sam $12.50. Sam remembers." It is about no event, so there is no name to put before it.
- **A2-6: the host's name is bold once.** The second "Sam" in "Sam remembers." is plain.
- **A2-7: a nudge whose row is missing something its sentence needs** (what to bring, say) reads as Standard rather than with a gap.
- **A2-8: the voices use the App icon picker's check mark,** so the two pickers look and move the same.

## Names added or changed

None in `docs/names.json`: no table or server function.

## For the other parts

- **The themes are in:** the row and the page wear the group's theme like the rest of the app. The Theme row and this one now sit in the same list, so four golden pictures of `themes-1` were made again: `V2ThemeSettings`, `V2ThemeSettingsPicked` and their dark twins, with the Nudge voice row added and nothing else changed. `V2PlusDelete` and its dark twin (`plus-1` D) too: the row shows behind the sheet.
- **`plus-1` C:** its Rounds+ row goes above this list, so the goldens of `V2NudgeVoiceRow` and those six may change with it.
- **Tests:** `pumpApp(nudgeVoices:)` takes a `FakeNudgeVoiceRepository`.

## Known bugs and rough edges

- **A row inside `Unfold` loses the thin line above it,** which is drawn on the pixel over the row. This row leaves room for that pixel. The owner's Album row still has no line above it; that is older and not this part's.
- **Phones on 1.6** get the voiced push but a Standard bell row (Decided 27).

## Done-when checks

| Line | State | How |
| --- | --- | --- |
| The row, the page, the three voices and the failure match their boards, light and dark | Passed | Ten goldens, each set beside its board |
| A free group and a member don't see the row | Passed | `nudge_voice_row_test.dart` |
| After a lapse the row is gone | Passed | `nudge_voice_row_test.dart`, `nudge_voice_screen_test.dart` |
| After a lapse nudges are Standard | Passed on the server | A1's database tests |
| Tests for the pick, the failed save, the samples keeping their size, and the bell in each voice | Passed | `test/features/nudge_voice/`, `inbox_nudge_voice_test.dart` (all 16 nudges, word for word) |
| On real phones | Not run | The steps below |

## Phone steps

On a debug build with two phones, or a phone and a simulator:

1. Sign in as the owner of a group on phone 1. With no test pass on, open Group settings: there is no Nudge voice row.
2. Turn a test pass on for the group: `select public.set_test_plus('<group id>', 'active');` in staging's SQL editor, with its test switch on (`docs/RELEASES.md`). Nudge voice opens under Nudges, saying Standard.
3. Open it and tap Playful. The check pops across, and the three samples change one after another without changing size.
4. Go back. The row says Playful.
5. From an event where the person on phone 2 hasn't answered, nudge them. Phone 2's push reads "Sam is saving you a spot. Are you in?" with the event's name over it, and its bell reads "Game night · Sam is saving you a spot. Are you in?", with the owner's own name and event.
6. On phone 2, open the same group's settings: no Nudge voice row.
7. Turn on airplane mode on phone 1 and pick Dry. The check goes back to Playful and a toast says it couldn't change.
8. Turn the test pass off with the page open (the same line with `'off'`). The page closes, the row is gone, and the next nudge is in the usual words. The one from step 5 keeps its Playful words.

## Checks

- `python3 scripts/check_all.py` and `flutter analyze`: clean.
- The tests this part touches (nudge voice, inbox, manage, navigation, strings, themes, Rounds+) and every board shot pass. The only older goldens that changed are the six above. The full suites run on the pull request.
- The database tests were not run here: nothing in `supabase/` changed.
