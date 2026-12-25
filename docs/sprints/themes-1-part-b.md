# Themes piece 1 · Part B · The four themes in the app

Built Dec 25, 2026 on `themes-1/engine`, cut from `dev` at `8e9f8e0` (Part A merged). No pull request of its own: the join merges this branch and Part C's on `themes-1/themes` and opens the one pull request "Themes 1 · Four themes". From `docs/sprints/themes-plan.md`, piece `themes-1`, Part B.

The close folds this note into `docs/sprints/themes-1.md`.

## What was built

Builds 2, 3 and 6. Nothing changes on screen for anyone yet: no group has a theme until Part C gives it a way to keep one. A development build can try one from Settings (B6).

- **The four themes, generated** (Builds 2). The design system's theme file is now in the repo as `design/system/themes/themes.json`, with its four stylesheets and `design/system/themes.md` beside it. `tool/generate_theme.dart` reads it together with `design/tokens.json` and writes three new files in `lib/core/theme/generated/`:
  - `group_theme.dart`: `enum GroupTheme { original, ocean, forest, sunset, mono }`, with `GroupTheme.named(id)` for the id a group keeps (null or unknown gives `original`).
  - `group_theme_colors.dart`: `GroupThemeColors.oceanLight`, `.oceanDark` and so on, each a whole `AppColors`, and `GroupThemeColors.of(theme, brightness)`.
  - `group_theme_shadows.dart`: the same for `AppShadows`.

  A theme lists only the tokens it changes; every other token keeps the app's own value, so the status colors and Part A's five member colors stay as they are. `AppTheme.of(theme, brightness)` builds the `ThemeData`; `AppTheme.light` and `.dark` are the `original` look and are the same objects as before.
- **`accent-on-primary`** (Builds 2), a new color token: `coral` in the app's own look, and each theme's own value. The opened birthday card's name and the coral confetti on its plum read it (`card_hero.dart`, `card_confetti.dart`). It is in the design system (`tokens.json`, `tokens.css`, `api/tokens.md`, `themes.md`), in `design/tokens.json` and in `design/system/rounds-tokens.css`.
- **The theme follows the group** (Builds 3), in `lib/core/appearance/`:
  - `group_theme_source.dart`: `GroupThemeSource`, the one small interface Part C fills (see "For the other parts"), and `NoGroupThemes`, today's stand-in, which answers `original` for every group.
  - `group_theme_providers.dart`: `groupThemeProvider(groupId)` and `shownGroupThemeProvider`, the look the app shows now. It is the selected group's theme while that group's tabs can be reached, and `original` everywhere else: signed out, sign-in, setup, Allow notifications, No connection, Update required, and inside a one-off.
- **The change itself** (Builds 6): `lib/core/appearance/group_theme_fade.dart`, `GroupThemeFade`, wrapped round every screen in `lib/app.dart`. When the shown look changes, every color and shadow moves from the old look to the new over `duration-base` on `ease-settle`. Under Reduce Motion it is a plain cut. Light and dark still switch at once. Nothing under it is rebuilt from scratch and no text changes size.
- **"Try a theme"**, development builds only: one row under Appearance in Settings (`lib/features/settings/settings_try_theme.dart`) that shows the selected group in the next look each time it is tapped. See B6.

## What was left out, and why

- **The picker, the setting on the group and its server rule** are Part C. Until then `groupThemeSourceProvider` answers `original`.
- **Board shots of the seven screens per theme** come at the join (Decided 5), once B and C are together.
- **No motion board exists for the change of theme.** The plan lists it under "Needs boards" with the picker's. The crossfade is built from the plan's words (B3). If the board, when drawn, shows something else, the change is in `GroupThemeFade` alone.

## Schema changes

None.

## Decisions made along the way

- **B1** (Caleb, Dec 25, 4:30 PM Central, on a card in this part's thread): the theme files are copied into `design/` and `accent-on-primary` is added to the tokens there and in the design system. `design/` is read-only without his yes.
- **B2** (default, waiting on Caleb): **where the theme shows.** The plan says screens outside a group keep today's look and names sign-in and your profile. The theme is applied to the whole app while a group's tabs can be reached, so Home, Events, Crew, Money, You, Settings and every page and sheet opened from them wear it. That matches the approved Settings board, which is themed and keeps the tab bar. "Your profile" is read as the Your profile step of setup, which keeps today's look with the rest of setup. Launch, Welcome, the invite's QR tile and the load-in cover keep the original light look as they always have (`KeepLight`).
- **B3** (default, waiting on Caleb): **the crossfade** is `duration-base` (450 ms) on `ease-settle`, colors and shadows only. A switch of group plays Motion 18 as before, with the colors fading under it.
- **B4** (default): **light shadows are cast in the theme's own ink.** `themes.json` lists no shadows, and the app's light shadows are drawn in `text`. The generator swaps that ink for the theme's `text` and keeps each shadow's strength. This is what the four stylesheets have, and a test compares every shadow with them. Dark shadows are black in every look.
- **B5** (default): **free and lapsed groups** get today's look through the interface's contract: `themeOf` answers `original` for a group with no pick, a free or lapsed group, or a group it doesn't know. The app has no reading of a group's pass yet, so the rule lives with whoever fills the interface.
- **B6** (default, waiting on Caleb): **"Try a theme" in Settings**, for development and profile builds. It is the debug-only way to switch that this part was asked for. What is tried is kept per group, on the phone, until the app closes (`triedGroupThemesProvider`). It is off unless `main()` turns it on (`tryGroupThemeOfferedProvider`, on when the build is not a release build), so tests, goldens and release builds never show it, and a release build ignores anything tried.
- **B7** (default): **`accent-on-primary` is a real token** and not a value known only to the themes. In the app's own look it points at `coral`, so nothing shipped changes. Each theme sets its own in `themes.json`.
- **B8** (default): a theme id is the enum's name (`ocean`, `forest`, `sunset`, `mono`), as `themes.json` spells it. The generator refuses a theme called `original`, two themes with one id, and a theme that changes a token `tokens.json` doesn't have.

## Names added or changed

No tables or server functions, so `docs/names.json` doesn't change. New token: `accent-on-primary`. New strings: `settingsTryTheme`, `settingsTryThemeDetail`, `groupThemeOriginal`, `groupThemeOcean`, `groupThemeForest`, `groupThemeSunset`, `groupThemeMono`.

## For the other parts

- **Part C fills `GroupThemeSource`** (`lib/core/appearance/group_theme_source.dart`) by overriding **`groupThemeSourceProvider`** (`group_theme_providers.dart`). One method: `GroupTheme themeOf(String groupId)`. It must answer at once from what the phone already holds, and `original` for a group with no pick, a free or lapsed group, or an unknown group. A Riverpod provider that watches the group's row and returns a source is enough: when it gives a new answer, `shownGroupThemeProvider` follows and the app crossfades, which is how a member's phone picks up a change (Done when 4).
- **Part C** turns the id a group keeps into a look with `GroupTheme.named(id)`, and names the looks in the picker with `groupThemeName(strings, theme)` (`settings_try_theme.dart`) and the `groupTheme*` strings. A preview of a look reads `GroupThemeColors.of(theme, brightness)`; wrap a preview in a `Theme` made by `AppTheme.of(theme, brightness)` to draw real widgets in it.
- **Part C or the join** decides whether "Try a theme" stays once the picker exists. It is one file, one line in `settings_screen.dart`, two providers and two strings.
- **The join's board shots** can pump any screen in a look by overriding `groupThemeSourceProvider` with a source that answers that look (`FixedGroupThemes` in `test/core/appearance/group_theme_providers_test.dart`), or by wrapping a screen with `wearing()` from `test/theme/worn_theme.dart`, which now wears the four real themes.
- **Outside what this part owns:** `card_hero.dart` and `card_confetti.dart` (the card's name and confetti read the new token), `settings_screen.dart` (one line), `test/features/birthday/card/card_kit.dart` (`pumpUnderCard` takes a `theme`), and Part A's `fixed_colors_test.dart`, which now wears each of the four real themes.
- **The design system is at version `1798237890-7137`** with `accent-on-primary`. `/mnt/project-files/design/everyday-themes/apply_to_repo_design.py` is the script that wrote `design/` from it.

## Known bugs and rough edges

- **The app's own dark look draws the birthday card's name at 1.96 to 1** (coral on the violet plum). It shipped that way in 1.6.0 and this part doesn't change it. The approved check (`themes.py`) fails on it, and the contrast test records it as the one known pair under the floor, with a test that fails if it ever stops being true. Giving the original dark look its own `accent-on-primary` would fix it and would change the card's dark goldens. Caleb's call.
- **Coral sits on plum in a few places outside the seven boards:** the line that drains along the bottom of a toast, the brand mark where it is drawn on plum, and Secret Santa's match burst. They read `coral`, as shipped, so in a theme they show the theme's accent on its plum, which is under 3 to 1 on six of the eight sides (1.7 to 1 at the lowest, Mono light). None of them carries words, so nothing is unreadable, but they are faint. Pointing them at `accent-on-primary` would change nothing in the app's own look. Not done here because they are not on the approved boards; a look at each in the four themes is worth a phone step at the close.
- **A birthday card from another group** opens in the selected group's theme, because the theme is the selected group's.
- **The envelope and the gift chip-in** draw their confetti on the page, not on plum, and keep plain `coral`.

## Done-when checks

2. **Each theme matches its seven approved boards, light and dark:** the colors and shadows half is passed. `test/theme/group_themes_test.dart` compares every color and both shadows of all eight sides with the four board stylesheets. The screens half is the join's board shots: not run.
3. **Every text and button color in each theme passes the contrast check that runs in CI:** passed. `test/theme/token_contrast_test.dart` runs every pair the boards draw, and five more a theme adds, over the app's own light and dark and the eight theme sides (511 checks). CI runs it with every other test. The approved `themes.py` says the same.
5. **Switching between two groups with different themes changes the look with the crossfade, and Reduce Motion gets a plain cut:** passed on fakes, in `test/core/appearance/group_theme_app_test.dart` (the whole app, two themed groups and one with none) and `group_theme_fade_test.dart`. On a phone: step 1 below.

Done when 1 was Part A's. 4 and 6 are Part C's.

## Phone steps

1. Run a development build on a simulator and sign in as someone in two groups. Open Settings from You. Under Appearance, tap **Try a theme**: the whole app fades to Ocean, tab bar and all. Tap again for Forest, Sunset, Mono, then back to Original.
2. Leave the first group in Ocean. Switch to the other group: the look fades back to the original as the new group arrives. Switch back: Ocean again.
3. In Ocean, set Appearance to Dark: the app turns to Ocean's dark side at once, with no fade.
4. Turn on Reduce Motion in the phone's Accessibility settings and repeat step 1: each tap is a plain cut.
5. In a themed group, as someone whose birthday card is waiting, open the card: the name under "Happy birthday," reads clearly on the card's top, in each of the four themes.
6. Open a one-off from a themed group: it shows in the original look. Sign out: Welcome is in the original look.

## Checks

On this branch, Flutter 3.50.4:

- `python3 scripts/check_all.py`: clean (names, references, 2218 Dart files, release guards, push words, 220 built boards, 9 tour stops).
- `python3 scripts/selftest.py`: 174 of 174.
- `flutter analyze`: no issues.
- `flutter test test/theme test/core/appearance test/app_test.dart test/features/settings test/features/birthday/card test/core/navigation/group_switch_test.dart`: 773 passed.
- `flutter test test/board_shots/board_shots_test.dart`: 434 passed, no golden changed.
- `/mnt/project-files/design/everyday-themes/themes.py`: the four themes pass, light and dark.
- The whole suite and the database tests were not run here; they run on GitHub when the join opens its pull request. No migration, so nothing for the database tests.
