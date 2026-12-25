# Themes piece 1 · Part A · Fixed colors

Built Dec 25, 2026 on `themes-1/fixed-colors`, cut from `dev` at `fdd4fd2`, pull request 163 into `dev`. From `docs/sprints/themes-plan.md`, piece `themes-1`, Part A. This branch's first commit brings that plan into the repo unchanged.

The close folds this note into `docs/sprints/themes-1.md`.

## What was built

Builds 1 ("Colors that never change get their own names first"). Nothing changes on screen.

- **Five new color tokens,** in the design system (Rounds Foundation, `tokens.json`) and its copy here, `design/tokens.json` and `design/system/rounds-tokens.css`. They hold today's values, written out:

  | Token | Light | Dark | What it is |
  | --- | --- | --- | --- |
  | `member-plum` | #2A1745 | #7250D3 | The plum avatar's ground. Its letter stays `on-plum` |
  | `member-coral` | #FF6B4A | #FF6B4A | The coral avatar's ground, and the heart's fill |
  | `on-member-coral` | #2A1745 | #140B22 | The letter on it |
  | `member-lavender` | #CDBFE3 | #5C4792 | The lavender avatar's ground |
  | `on-member-lavender` | #2A1745 | #F4EFFA | The letter on it |

- **`lib/core/theme/generated/app_colors.dart`** is generated again from the tokens: `memberPlum`, `memberCoral`, `onMemberCoral`, `memberLavender`, `onMemberLavender`. No other generated file changed.
- **The avatar** (`lib/core/widgets/avatar/avatar_color.dart`): `AvatarColor.plum`, `.coral` and `.lavender` take their ground from the member colors, and coral's and lavender's letters from `on-member-coral` and `on-member-lavender`. Every avatar in the app gets its ground and letter from this one file, so no screen's code changed.
- **The heart** (`lib/features/chat/chat_reaction_art.dart`): Love's fill is `member-coral`.
- **The design system's words** say the same: the Avatar README and preview, the brand book's line on avatar colors, and `themes.md`, where "what the build needs first" now says the tokens exist. `design/system/` here has the same edits to its Avatar README, its preview and its README.

## What was left out, and why

- **Going, Maybe, needs a reply and delete needed no change.** They already had names of their own that no theme changes: `mint`, `mint-tint` and `mint-ink`; `sunny-tint` and `sunny-ink`; `coral-tint` and `coral-ink`; `danger` and `on-danger`. The chips, the date tiles and the delete buttons read those and never `plum`, `coral` or `lavender` (checked in `lib/core/widgets/chip/`, `date_tile.dart` and `button_tone.dart`).
- **`accent-on-primary`** and the themes themselves are Part B.

## Schema changes

None.

## Decisions made along the way

- **A1** (Caleb, Dec 25, 2:53 PM Central, on a card in this part's thread): the five names go into the design tokens, in the design system and in its copy in `design/`. `design/` is read-only without his yes.
- **A2** (default): **the names are the design system's own,** from its `themes.md`, which Caleb approved on Dec 24. There is no `on-member-plum`: the letter on a plum avatar is `on-plum`, white in today's look and in all four themes.
- **A3** (default): **the five are written out as values, never as pointers** to `plum`, `coral`, `lavender`, `text` or `bg`. A pointer would move when a theme changes what it points at. `test/theme/fixed_colors_test.dart` holds this.
- **A4** (default): **the heart has no token of its own.** Its fill is `member-coral`, as `themes.md` and the approved theme boards have it. Its outline stays `on-sunny` and its shine `on-plum`; `on-sunny` follows a theme's ink, as on those boards.
- **A5** (default): **`sunny` and `mint` avatars keep `sunny` and `mint`.** No theme changes those two, and the design system gives them no member names.
- **A6** (default): `lavender`'s usage note no longer calls it a member color.
- **A7** (default): two generator tests said that nothing keeps the old plum once `plum` changes. That is no longer true by design, so they now say exactly which three colors keep it (`memberPlum`, `onMemberCoral`, `onMemberLavender`) and count that nothing else does.

## Names added or changed

No tables or server functions, so `docs/names.json` doesn't change. The five token names are in the table above.

## For the other parts

- **Part B:** a group's theme must leave the five member colors alone. The design system's `themes/themes.json` lists only what a theme changes and doesn't list them, so reading every other token from `tokens.json` does it. `test/theme/worn_theme.dart` is a stand-in theme (another `plum`, `coral`, `lavender`, `text` and `on-coral`) that `fixed_colors_test.dart`, `avatar_test.dart` and `chat_reaction_art_test.dart` wear. Swap in the four real themes there once they exist.
- **Part B:** the letters on the other avatar colors (`on-sunny`, `on-mint`, `on-sky` and the rest) do follow a theme's ink in `themes.json`. Only `on-member-coral` and `on-member-lavender` are fixed.
- **Part B:** these keep the brand colors on purpose and will change with a theme, as `themes.md` says: the picked answer in a choice control and other picked controls (`plum`), unread dots and counts, the Up next tile and the new-messages line (`coral`), your own reaction's badge and the group tile (`lavender`).
- **Part B:** the status tints are fixed, but a theme's `text` sits on them in places (the day on a date tile over `coral-tint`, `mint-tint` and `sunny-tint`). The themes' contrast check should hold `text` on each tint.
- **Boards:** the feature canvases each carry their own copy of the token sheet, and those copies don't have the five names yet. The Themes canvas's theme files define them. A board outside a theme file that uses `--member-*` needs its canvas's sheet refreshed first.
- Outside what this part owns, two tests changed by a line each because they name an avatar's ground: `test/features/santa/plum_faces_test.dart` (now `memberPlum`) and the two generator tests in A7.

## Known bugs and rough edges

- **The design system and the app disagreed on `coral-ink` in light. Settled.** The design system had #996E63; `design/tokens.json` and the app have #8A2E17, which is the one that gives the 7.0:1 its note promises on `coral-tint` (#996E63 gives about 3.6:1). It was like this before this part. Caleb said to set the design system back to the app's value (Dec 25, 2026), and it now has #8A2E17. Nothing in the repo changed for it.
- **The design system's generated token sheet and token card** (`tokens.css`, `api/tokens.md`) don't list the ten member colors of Dec 7. The five new ones were added to both by hand, as the design system's rules ask; the page writes both again the next time someone saves on it.

## Done-when checks

1. **"Step 1 lands with no golden changing":** passed. `flutter test test/board_shots/board_shots_test.dart` ran with CI's Flutter (3.50.4) and every built screen matches its golden, light and dark. No file under `test/goldens/` changed. The pull request has no "Look changes".

Lines 2 to 6 are Parts B and C.

## Phone steps

None are needed: nothing changes on screen. For a quick look on a simulator, open Crew in a group with a plum, a coral and a lavender face and a chat with a heart reaction, in light and dark. They should look as they did.

## Checks

- `python3 scripts/check_all.py`: clean (names, references, Dart rules, release guards, push words, 220 built boards, 9 tour stops).
- `python3 scripts/selftest.py`: 174 of 174 passed.
- `flutter analyze`: no issues.
- `flutter test` over `test/theme`, `test/core/widgets`, `test/features/chat`, `test/features/santa` and the eight other golden tests (birthday and the host row): all passed.
- `flutter test test/board_shots/board_shots_test.dart`: all 434 passed, no golden changed.
- The full suite runs on GitHub (Caleb, Dec 13).
