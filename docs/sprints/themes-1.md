# Themes piece 1 · Ocean, Forest, Sunset, Mono

Dates: Dec 25 to 28, 2026. Status: built and merged into `dev`; waiting on Caleb's phone steps. A piece has no sprint tag. It ships with 2.0.

Plan: `docs/sprints/themes-plan.md`, approved by Caleb on Dec 25, 2026, amended on Dec 27, 2026 (4:27 PM Central) by `docs/sprints/hidden-plan.md`, which also holds Part C's hand-out.

- Part A · Fixed colors: [`themes-1-part-a.md`](themes-1-part-a.md) (`themes-1/fixed-colors`, [PR 163](https://github.com/CalebTB/Rounds/pull/163), merged Dec 25)
- Part B · The four themes in the app: [`themes-1-part-b.md`](themes-1-part-b.md) (`themes-1/engine`, in PR 199)
- Part C · The picker: [`themes-1-part-c.md`](themes-1-part-c.md) (`themes-1/picker`, in PR 199)
- The Join: [`themes-1-join.md`](themes-1-join.md) (`themes-1/themes`, [PR 199](https://github.com/CalebTB/Rounds/pull/199), merged Dec 28, 11:11 AM Central)

The close is on `themes-1/close`; phone steps in [`themes-1-phone-steps.md`](themes-1-phone-steps.md). Nothing has been run on a phone.

## What was built

The owner of a Rounds+ group picks a look, and everyone sees that group in it, light and dark. A free group has the app's own look and no Theme row.

**Colors that never change** (Part A, Builds 1). The plum, coral and lavender avatars and the heart have tokens of their own, so a person looks the same in every group.

**The four themes** (Part B, Builds 2, 3 and 6). Generated from `design/system/themes/themes.json`. The look follows the selected group on every screen of its tabs; sign-in, setup, one-offs, No connection and Update required keep the original. A change is a crossfade of colors and shadows over `duration-base` (`GroupThemeFade`), a plain cut under Reduce Motion. A new token, `accent-on-primary`, is the accent where it sits on `plum`.

**The picker** (Part C, Builds 4 and 5). Theme in Group settings, only with Rounds+: the owner's opens the picker, a member's is to read. `V2ThemeSettings`, `V2ThemePick`, `V2ThemePicked`, `V2ThemePickedForest`, `V2ThemePickedSunset`, `V2ThemePickedMono`, `V2ThemeSettingsPicked`, `V2ThemeFailed`, `V2ThemeMember`; Motions 72 and 73. The phone keeps a copy, so Rounds opens in the theme. A pick outlives Rounds+ and comes back with it.

**Pictures** (the Join). The nine boards and the seven approved screens in each theme, light and dark: 74 goldens.

**From the close,** each with its test:

- **A group joined while Rounds was open stayed in the original look** (Z1, the review's one must-fix), and its Group settings said Original, until the app was left and opened again. The picks are now read again when the person's groups change.
- **Retry on an old failure could undo a newer pick** (Z2). Another tap in the picker sends the last one's toast away.
- **The accent is visible on a theme's plum outside the birthday card too** (Z3): the line that drains along a toast, the brand mark and the dots of Secret Santa's match read `accent-on-primary`. It was as low as 1.7 to 1.
- **The name on the original dark birthday card is a lighter coral** (Caleb, Dec 28, on a card with a picture of both). `accent-on-primary` is `#FFB5A4` in the app's own dark look, 3.3 to 1 on its purple, where coral was 1.96. The confetti turns with it, and so do the three places in Z3. Light doesn't change.
- **The owner's Album row in Group settings has its line** (Z4), which its board draws. Photos piece 1 built it without one.
- **A test of a pick on a real server** (Z5): `test/local_stack/group_themes_local_stack_test.dart`.

## What was left out, and why

- **The plan's "not in 2.0":** Christmas and New Year's, custom colors, one theme per person, and themed pushes, icon, launch screen or website. The review found none of them built.
- **Board shots as screenshots** (`/board-shots`): after 2.0 ships.

## Schema changes

Nothing at the close. `20261227234500_group_themes.sql` (Part C, renamed by the Join) is on staging since PR 199 and not on live: the table `group_themes`, sent live, and `set_group_theme(group_id, theme)`. It uses RD001, RD006, RD021 and RD105; **the next free code is still RD110.**

## Decisions made along the way

The plan's Decided 1 to 5 stand, and so do C1 to C5, approved with the hand-out. Caleb's own along the way: the softer light colors (Dec 27), B1 and C6 (the copies in `design/`), C7 (the spec's row), and at the close, on a card on Dec 28, two answers on cards on Dec 28: `design/system/themes.md` and the four theme files' first lines say the themes are in the app, and the dark birthday card's name is lighter.

These are defaults, each waiting on Caleb. The full wording is in each part note.

- **B2.** The theme shows on every screen reached from a group's tabs, You and Settings included. **B3.** The crossfade's timing, drawn since in Motions 72 and 73 and approved. **B4.** Light shadows are cast in the theme's own ink. **B5.** A free or ended group gets the original look. **B7, B8.** The new token, and the themes' ids. B6, "Try a theme", is gone (C4).
- **C8.** The failure toast has Retry, like every other; the board shows words only. **C9.** The picker closes by itself when Rounds+ ends. When someone else becomes the owner it closes at the next tap, which the server refuses: the group isn't heard live. Part C's note reads as if both were at once. **C10.** The last tap wins. **C11.** From Your groups only the check moves; the app keeps the selected group's look. **C12.** The phone's copy is forgotten at sign-out. **C13.** The picker has its own check mark.
- **J1.** The themes' 56 goldens have a folder of their own and aren't in `design/`. **J2.** A theme shot differs from the screen's own shot in color only. **J3.** The review ran at the close.
- **Z1.** The picks are read again whenever the person's groups change, a group left included. **Z2.** Any tap in the picker sends the toast on screen away, whatever it said. **Z3.** `accent-on-primary` is the accent on `plum` everywhere, not only on the card. With the lighter dark value this also turns the toast's line, the brand mark on purple and the match's dots a lighter coral in the original dark look, which the card Caleb answered didn't name. **Z4.** `UnfoldingRow` (`lib/core/widgets/list_row/`) is a list row that comes and goes with its line; Theme and Album use it. **Z5.** The local-stack test turns the test switch on with `supabase db query`, in the local database only.

## Names added or changed

In `docs/names.json`, from Part C: the table `group_themes` and the function `set_group_theme`. Tokens: the five member colors (Part A) and `accent-on-primary` (Part B). Strings: one block of `groupTheme…`. Nothing new at the close.

## Known bugs and rough edges

- **A pick made in the first seconds after the live server wakes can be missed by a phone that has just opened.** Supabase says a phone is listening one to three seconds before it is (measured at the close on a local server that had just started). That phone shows the pick the next time Rounds comes to the front. Everything live in the app listens the same way, so a fix belongs to all of it.
- **A pick isn't kept for later without a connection:** it goes back, with the toast.
- **A birthday card from another group** opens in the selected group's theme.
- **The person who picked can be read by the group's members** (`picked_by`), as an id with no name, even after they leave. The app never reads it.
- **A seven-screen rule:** a change to Home, an event, the crew chat, Money, the event menu, the opened birthday card or Settings remakes its eight theme goldens too (`docs/board-shots.md`).

## Done-when checks

"Passed" means in the tests. No line has been run on a phone.

1. **Step 1 lands with no golden changing.** Passed: PR 163.
2. **Each theme matches its seven approved boards, light and dark.** Passed: every color and shadow is compared with the boards' stylesheets (`group_themes_test.dart`), and the Join looked at all 56 pictures beside their boards; the close's review looked at them again on their own. **Not run:** phone steps 2 and 5.
3. **Every text and button color in each theme passes the contrast check in CI.** Passed: `token_contrast_test.dart`. The one pair it had to leave out, the original dark card's name, is held with the rest since the close.
4. **A member's phone picks up a change within a few seconds, without restarting.** Passed on the fakes, and on a real local server through the app's own code (Z5), but for the first seconds after that server wakes, above. **Not run:** phone step 3.
5. **Switching groups crossfades, and Reduce Motion is a plain cut.** Passed: `group_theme_app_test.dart`. **Not run:** phone steps 5.3 and 6.
6. **A free group can't set a theme, by the server's rule.** Passed: `group_themes_test.sql`, the access audit, and Z5 for a group that never had Rounds+ and one whose Rounds+ ended. **Not run:** phone steps 1 and 9.

## Checks at the close

On `dev` at `32b75e5`, with every part in, Dec 28, 2026:

- `python3 scripts/check_all.py`: clean. `flutter analyze` (Flutter 3.50.4, CI's): no issues.
- The database tests on a real local Supabase stack: 118 files, 6,115 checks, all passed. `supabase db lint`: no errors.
- The whole `flutter test`: GitHub's run on that commit, all eight parts green, with the Android build, the Edge Function tests and "Migrations and access tests".
- **A pick on a real server** (Z5), through the app's own code: heard and read by another member, unheard outside the group, silent when nothing changed, refused before Rounds+, after it, and to anyone but the owner.

On `themes-1/close`, with the fixes and `dev` at `ba34572` merged in: `check_all.py`, `selftest.py` and `flutter analyze` clean; every board shot; and the tests of themes, Group settings, the album, Secret Santa, the birthday card, the shared widgets, Rounds+ and the strings. The tests for Z1 and Z2 fail without the fixes. GitHub runs the whole suite on the pull request.

**Goldens changed:** `DarkV2BdayCardOpen` and `DarkV2BdayCardThanks`, shipped, for the lighter name; `V2ThemeSettings` and `V2ThemeSettingsPicked`, light and dark, for the Album row's line. The birthday card's own three dark pictures (`test/features/birthday/card/goldens/dark/`) changed with the name too, and the four dark Nudge voice pages (`DarkV2NudgeVoice`, `Dry`, `Failed`, `Playful`, merged from `plus-2`) with the app mark on their sample notices. None else.

**The access audit** (`rls-auditor`): no hole. Only members read their group's theme; only the owner of a group with Rounds+ sets it; nobody writes the table straight; someone removed, someone who left, a deleted account and someone signed out get nothing; a pick racing a change of owner waits and is refused. It ran as the seven test people on a stand-in database without the live server. The live half was run after it (Z5): Jordan hears each pick, and Alex, in no group, hears and reads nothing. Not tested: what a listener outside the group hears when a whole group is deleted. By the platform's own rules it is that group's id and nothing else, as the migration says.

**The review** (`reviewer`) against the plan and boards: every Builds line there, nothing out of scope, no screen left without its goldens. One must-fix (Z1) and small ones: Z2 and Z3 fixed here, C9's wording put right above. A screen reader hears each row's name and which one is on, not its line of colors, as the board has it.

**The tour.** No stop changes. Nothing a stop points at moved, and Theme can't be one: a free group doesn't have it.

## Where the next piece picks up

There is no `themes-2`. What follows from this one:

1. **Caleb's phone steps** (`themes-1-phone-steps.md`), and the defaults that wait on him.
2. **A pull request that changes one of the seven themed screens** remakes its theme goldens. `photos-2`'s (PR 203) does for the event menu.
3. **New drawing on `plum`** uses `accentOnPrimary` for the accent, never `coral`.
