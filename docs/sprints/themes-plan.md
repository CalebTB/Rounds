# Themes · the plan

**Approved by Caleb on Dec 25, 2026** ("approved of all plans", project chat, 2:48 PM Central), with the Decided lists as written. Part of `2.0-plan.md`. Written by the coordinator on Dec 25, 2026. The four themes were approved by Caleb on Dec 24 (Themes canvas, page "Everyday themes") and are in the design system as `project/themes.md` and `project/themes/`.

**Amended Dec 27, 2026** (approved by Caleb, 4:27 PM Central): a free group never sees Rounds+ outside the Buy screen. See `hidden-plan.md`.

**Depends on:** `plus-1` Part A in `dev` for the picker. Part A below needs nothing but this plan's approval.

## Piece `themes-1` · Ocean, Forest, Sunset, Mono

**Goal:** the owner of a Rounds+ group picks a look, and everyone sees that group in it, light and dark.

**Needs boards:** the theme picker in Group settings and the motion of the app changing theme. The themes themselves are approved.

**Builds**

1. **Colors that never change get their own names first.** Going, Maybe, needs a reply, delete, hearts and each person's avatar color stay the same in every theme. Three avatar colors and the heart borrow today's plum, coral and lavender, so they are split off before anything is themed. No screen changes look in this step.
2. **The four themes in the app,** generated from the design system's theme file, light and dark, with the extra "accent on primary" color the birthday card's name needs.
3. **The theme follows the group.** Switching group switches the look. One-offs and screens outside a group (sign-in, your profile) keep today's look.
4. **The picker** in Group settings: today's look plus the four, each with a small preview. Only the owner can change it; members see what is picked. The row shows only with Rounds+.
5. **Free and lapsed groups** have today's look and no Theme row. The pick is kept and comes back with Rounds+.
6. **The change itself:** a crossfade when the theme changes or you switch to a group with another theme.

**Done when**

1. Step 1 lands with no golden changing.
2. Each theme matches its seven approved boards, light and dark.
3. Every text and button color in each theme passes the contrast check that runs in CI.
4. A member's phone picks up a theme change within a few seconds, without restarting.
5. Switching between two groups with different themes changes the look with the crossfade, and Reduce Motion gets a plain cut.
6. A free group can't set a theme, by the server's rule.

## Decided

1. One theme per group, picked by the owner (my default; Caleb's Dec 8 words could mean each person picks).
2. Christmas and New Year's are not in 2.0.
3. No custom colors.
4. Push notifications, the app icon, the launch screen and the website are not themed.
5. Board shots for themes: seven screens per theme, light and dark, the same seven as the approved boards.

## Parts

| Part | What it builds | Branch | Starts after |
| --- | --- | --- | --- |
| A | Step 1, the fixed colors split off. Own small pull request | `themes-1/fixed-colors` | this plan approved |
| B | The four themes in the app, the theme following the group, the crossfade | `themes-1/engine` | A in `dev` |
| C | The setting on the group, its server rule, the picker. Files, first steps and defaults: `hidden-plan.md`, "`themes-1` Part C" | `themes-1/picker`, cut from `themes-1/engine` | B pushed, boards approved (both done) |
| Join | Merges B and C, board shots, one pull request "Themes 1 · Four themes" | `themes-1/themes` | B and C pushed |
| Close | Full checks, RLS audit, review, phone steps | `themes-1/close` | merged |

C starts from B's branch. Its files are in `hidden-plan.md`; Part A's are the color token files and the avatar and heart widgets.
