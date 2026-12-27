# Themes piece 1 · Part C · The theme picker

Built Dec 27, 2026 on `themes-1/picker`, cut from `themes-1/engine` at `882a267` with `dev` at `79a7dd8` merged in, so `hidden-1` is in it. No pull request of its own: the Join starts from this branch, which holds Part B, and opens the one pull request "Themes 1 · Four themes". From `docs/sprints/themes-plan.md`, piece `themes-1`, Part C, and the hand-out in `hidden-plan.md` ("`themes-1` Part C · The picker, ready to hand out"), both approved by Caleb.

The close folds this note into `docs/sprints/themes-1.md`.

## What was built

- **The softer light side** of Ocean, Forest and Sunset (Caleb, Dec 27), in a commit of its own, copied by script from the design system artifact (version `1798401397-83a1`), with the theme made again from it.
- **The nine boards, their dark twins, and Motions 72 and 73** are in `design/`, listed in `INDEX.md` and `index.json`.
- **The Theme row** in Group settings (`V2ThemeSettings`, `V2ThemeMember`), only while the group has Rounds+: under Group photo for the owner, under Owner for a member, who reads the pick and can't open it. `lib/features/group_theme/group_theme_manage_row.dart`.
- **The picker** (`V2ThemePick`, `V2ThemePicked`, `V2ThemePickedForest`, `V2ThemePickedSunset`, `V2ThemePickedMono`, `V2ThemeFailed`): Original and the four, each row wearing its own theme on the phone's light or dark side. A tap changes the look at once (Motion 72). A failed save puts it back with "Couldn’t change the theme. Try again."
- **The server:** `group_themes` and `set_group_theme`.
- **The source** behind `groupThemeSourceProvider`: `wornGroupThemesProvider`. The app opens in the theme the phone kept, before the server has answered, and follows a pick live while it is in front. A group without Rounds+ wears Original.
- **The way in:** the picker is a page under Group settings, from each of the places Group settings opens from (`app_routes.dart`, `app_tabs.dart`). It was added after `hidden-1` merged, as the plan says.
- **"Try a theme" is gone** from development builds (C4), with its file, its test, its two strings and its two providers.

## What was left out, and why

- **Goldens, board shots and `docs/built-boards.json`** are the Join's.

## Schema changes

`20261227230000_group_themes.sql`:

- **`group_themes`**: `group_id` (the key), `theme` (original, ocean, forest, sunset or mono), `picked_by`, `picked_at`. One row a group, none until the first pick. Members of the group read it, and it is sent live. Nobody writes it straight. It goes with its group.
- **`set_group_theme(group_id, theme)`**: refuses, in this order, someone signed out (RD001), someone not in the group (RD006), a member who isn't the owner (RD021) and a group without Rounds+ (RD105). A theme that isn't one of the five is refused by the table. Picking the one on now writes nothing, so no phone hears of it.

No new error code: RD105 `plus_only` is search's, and says the same thing. **The next free code is still RD110.**

## Decisions made along the way

C1 to C5 are the plan's, approved with it.

- **C6** (Caleb, Dec 27, 4:30 PM Central, on a card): the softer colors, the boards and the motions are copied into `design/`.
- **C7** (Caleb, Dec 27, 4:37 PM Central, on a card): the spec's data model gains `group_themes`. The names check needs every table to be there.
- **C8** (default, waiting on Caleb): **the toast has Retry.** The board draws the words alone. Every other toast about something that failed has Retry, from the one shared toast, so this one does too.
- **C9** (default): **the picker closes by itself**, back to Group settings, if Rounds+ ends or someone else becomes the owner while it is open.
- **C10** (default): **the last tap wins.** Tapping several themes quickly shows each at once and saves only the last after the save already on its way. One failure gives one toast, and the look goes back to the last theme that was saved.
- **C11** (default): **from Your groups**, the picker changes the group it was opened for. The app keeps the look of the group that is selected, so only the check moves.
- **C12** (default): **the phone's copy is one person's**, and is forgotten when they sign out.
- **C13** (default): the picker has its own check mark (`GroupThemeMark`), the same as App icon's, because `hidden-1` was changing that file at the same time. The two could be one shared widget later.

## Names added or changed

In `docs/names.json`: the table `group_themes` and the function `set_group_theme`. New strings are one block at the end of `app_en.arb` under `groupTheme`; the five theme names moved there. New amounts file: `lib/core/theme/group_theme_amounts.dart`.

## For the other parts

- **The Join** has the goldens, the board shots and the pull request left to do.
- **Words:** `groupThemeFoot` says Rounds+, and only a group with it reads it, so it is on the list in `test/l10n/rounds_plus_words_test.dart`. The free group's test looks for the Theme row.
- **Board shots:** `ThemeWorld` in `test/features/group_theme/group_theme_kit.dart` opens Group settings with Rounds+ and a pick. To see any screen in a theme, override `wornGroupThemesProvider` with a `WornGroupThemes`, as `test/core/appearance/group_theme_app_test.dart` does. `groupThemeSourceProvider` is already overridden in `pumpApp`, and Riverpod refuses a second override of it.
- **Any existing board shot of Group settings in a group with Rounds+** now has the Theme row. None changed on this branch.
- **Outside what this part owns:** `test/support/app_harness.dart` (`groupThemes`, `groupThemeMemory`), `supabase/tests/crew_access_test.sql` (its list of definer functions gains one; the plan named `definer_search_path_test.sql`, which didn't need to change), and `docs/spec/v1-feature-spec.md` (C7).

## Known bugs and rough edges

- **One more live channel.** The app listens to `group_themes` on every screen while it is in front, and to the selected group's pass when that group has a theme.
- **A pick isn't kept for later without a connection:** it goes back, with the toast.
- **Not from this part:** the owner's Album row in Group settings has no hairline above it, since `Unfold` cuts it. The Theme row draws its own. `album_manage_row.dart` was `hidden-1`'s.

## Done-when checks

2. **The themes match their boards:** the picker, the owner's row, the member's row and the failed save were drawn beside their boards, light and dark, and match, but for C8. The goldens are the Join's.
3. **The contrast check:** passed on all eight sides, in `test/theme/`.
4. **A member's phone follows within a few seconds, without a restart:** passed in the tests, on a fake server (`group_theme_screens_test.dart`). **Not run** on phones.
5. **Switching groups crossfades, and Reduce Motion is a plain cut:** passed (`group_theme_app_test.dart`, `group_theme_screens_test.dart`). **Not run** on a phone.
6. **A free group can't set a theme, by the server's rule:** passed (`supabase/tests/group_themes_test.sql`, as all seven test people).

## Phone steps

On staging, with the test switch on, after the Join is merged. Give The Usuals Rounds+ first: `select public.set_test_plus('<group id>', 'active')`.

1. **Pick one.** As the owner, open Crew, then Group settings. Theme sits under Group photo and says Original. Open it and tap Ocean. The check moves and the whole app fades to blue. Go back: the row says Ocean.
2. **A friend's phone.** With a second phone open on the same group, signed in as a member, pick Forest on the first. The second turns green within a few seconds, without being touched. In its Group settings, Theme says Forest and doesn't open.
3. **Opening again.** Close Rounds fully on both phones and open it. It opens in Forest, with no flash of the original look.
4. **Dark.** Turn the phone dark with the picker open. Every row turns to its dark side.
5. **No connection.** Turn on airplane mode and tap Mono. The app turns gray, then goes back, and the toast says it couldn't change.
6. **Switching groups.** Switch to a group without a theme. The colors fade to the original look. With Reduce Motion on they change at once.
7. **Rounds+ ends.** `select public.set_test_plus('<group id>', 'lapsed')`. The look goes back to the original and the Theme row goes, with nothing said. Set it active again: the theme comes back.

## Checks

Run on Dec 27, 2026, on this branch with `hidden-1` merged in:

- The whole Flutter suite: 8,735 passed, 25 skipped, none failed. It holds the board shots, and no golden changed.
- The database tests: all 116 files passed. They ran before `hidden-1` was merged in, which changed nothing under `supabase/`.
- `flutter analyze`: nothing found. `scripts/check_all.py`: clean. `scripts/selftest.py`: every check fails when its rule is broken.
- **Not run:** anything on a phone, and anything against a real Supabase server, live updates included.
