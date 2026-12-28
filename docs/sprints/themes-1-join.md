# Themes piece 1 · The Join

The Join of `themes-1`, from the approved plan `docs/sprints/themes-plan.md` with its amendment in `hidden-plan.md` (both approved by Caleb). Branch `themes-1/themes`, one pull request into `dev`: "Themes 1 · Four themes". Dec 27, 2026.

The close folds this note into `docs/sprints/themes-1.md`.

## What was joined

- Part C's branch `themes-1/picker` at `17cc32a`, which already holds Part B (`themes-1/engine` at `882a267`) and `dev` at `79a7dd8`. Part A reached `dev` before, in pull request 163.
- `dev` at `2a438ae`, with search in it (pull request 195), on Dec 28. Both added to the end of the strings file, `docs/built-boards.json` and `board_shots.dart`: both are kept, search first, and `lib/l10n/generated/` was made again. No golden of either changed.
- `dev` at `1f72f1a`, with the Rounds+ groundwork in it (pull request 198), the same day. The picker's page is now in `_overGroupSettings()` in `app_tabs.dart`, the list of pages over Group settings, beside the pass and Nudge voice.
- Each part's note is unchanged: `themes-1-part-a.md` to `themes-1-part-c.md`.

## What the Join built

Pictures and what makes them. Nothing in `lib/` or `supabase/` changed here.

- **The picker's nine boards** have board shots and goldens, light and dark (`test/board_shots/themes_1_shots.dart`), and are in `docs/built-boards.json` under `themes-1`, not yet shipped.
- **The seven approved screens in each theme**, light and dark: 56 goldens (the plan's Decided 5). Home, an event, the crew chat, Money, a menu, the opened birthday card and Settings, in Ocean, Forest, Sunset and Mono (`test/board_shots/theme_shots.dart`). The Mac script takes their screenshots with the rest.
- `docs/board-shots.md` says how the themes' pictures work, and `docs/SOURCES.md` lists the canvas Rounds Themes.

## What was left out, and why

- The plan's "Not yet", as in each part.
- `docs/HANDOFF.md`, the piece's own note and the phone steps file are the close's.

## Schema changes

None here. Part C's migration comes with this pull request, renamed from `20261227230000_group_themes.sql` to `20261227234500_group_themes.sql` (Dec 28). `plus-2` A1's migration (pull request 197) has the same timestamp, and `plus-3` N's (196) is at `20261227231500`, so this one now comes after both. Only the file's name changed; it had not run on any shared database.

## Decisions made along the way

Defaults, waiting on Caleb.

- **J1: the themes' 56 goldens have a folder of their own,** `test/goldens/themes/`, named as their boards on the canvas (`OceanHome`, `OceanDarkHome`). Those boards are the app's own seven boards in other colors and aren't in `design/`, so they aren't in `docs/built-boards.json` either, whose check wants every board there. A test fails if a picture there belongs to no shot. The other way was copying 56 more boards into `design/`.
- **J2: a theme shot is the screen's own shot with the theme on and nothing else changed.** So its crew chat says "Messages clear after a year", as the approved board does, though a group with a theme has Rounds+ and keeps its messages.
- **J3: no pass by the `reviewer` here.** The Join built no screen; the close runs it on `dev`. All 74 pictures were looked at beside their boards.

## Look changes

Added, 74 goldens:

- 18 for the picker, light and dark: `V2ThemeSettings`, `V2ThemePick`, `V2ThemePicked`, `V2ThemeSettingsPicked`, `V2ThemeFailed`, `V2ThemeMember`, `V2ThemePickedForest`, `V2ThemePickedSunset`, `V2ThemePickedMono`.
- 56 in `test/goldens/themes/`: the seven screens in four themes, light and dark.

Changed: none. Every golden already in `dev` still matches.

## Where the app differs from its boards

- The failed save's toast has Retry (C8), so its words take two lines.
- The owner's Album row in Group settings has no line above it. The board draws one. It isn't from this piece: `Unfold` cuts it (Part C's note).
- The tests' people stand in for the boards': seven members, not eight, and Sam owns the group on the member's screen.

## Names added or changed

None here. `everyGroupWears` (`test/support/every_group_wears.dart`) puts a theme on any test's app.

## For the close

- The phone steps in `themes-1-part-b.md` and `themes-1-part-c.md`. Part B's steps 1 to 4 use "Try a theme", which is gone: pick in Group settings instead.
- **Never run on a phone or against a real Supabase server.** A member's phone following a pick live (Done when 4) was only tried on a fake server.
- `design/system/themes.md` still says the themes "are not in the app yet". Changing it needs Caleb's yes.
- Part B's rough edges: the original dark birthday card draws its name at 1.96 to 1, and coral is faint on plum in three places outside the seven boards.
- `/board-shots` once this ships: the nine, and the 56 on the page "Everyday themes".

## Checks

Dec 27, 2026, on this branch:

- `python3 scripts/check_all.py`: clean, 332 built boards. `python3 scripts/selftest.py`: 174 of 174.
- `flutter analyze`: no issues.
- Every board shot, the folders round themes (`group_theme`, `manage`, `rounds_plus`, `test/theme`, `core/appearance`, `l10n`, `docs`) and search: 1,651 tests passed, run again on Dec 28 with search merged in.
- With the groundwork merged in: navigation, `group_theme`, `manage`, `rounds_plus`, `plus` and the picker's and themes' board shots, run again on Dec 28, passed.
- The database tests: all 116 files passed, on a scratch Postgres.
- The whole app suite ran on GitHub, on the pull request. Part C ran it here on the same `lib/`: 8,735 passed.
