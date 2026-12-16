# What's new piece 1 · Part D · Release steps

Built Dec 16, 2026 on `whats-new-1/release-steps`, pull request 110 into `dev`. From the approved plan for What's new piece 1 (`whats-new-1-plan.md`, which Part G commits to `docs/sprints/`), Part D.

The close folds this note into `docs/sprints/whats-new-1.md`.

## What was built

Builds line 13, the release steps for every release from now on (Caleb, Dec 16, 2026: every store release shows a preview, fixes included, with no opt-out).

- **`docs/releases/TEMPLATE.md`** gains a "Preview cards" section after "What's new": a `### ` card per feature (title, line, optional where, picture, optional "only on"), then `### Also new` with up to five lines. Its guidance says every release has cards, a hotfix too, and what a fixes-only release's one card looks like. There is no "no preview" line. "Before submitting" gains: open the preview on the TestFlight build from Settings and check it matches the notes.
- **`docs/RELEASES.md`**: release step 1 writes the preview cards in `lib/features/whats_new/` next to What's new, with `whatsNewVersion` set, and removes the last release's card strings and pictures (Decided 16). Step 3 lists the two new ways the release check fails. Hotfix step 1 writes the cards too. A new "Preview cards" section says the rule in one place. The pieces table says the check covers the cards.
- **`scripts/release.py`**: on a release (a pull request into `main` that changes the app, a hotfix included) it now also fails when:
  - the notes have no `## Preview cards` section;
  - that section has no card;
  - `lib/features/whats_new/release_cards.dart` is missing, or has no `const whatsNewVersion = 'X.Y.Z';` line;
  - that version isn't `pubspec.yaml`'s.
- **`scripts/selftest.py`**: a "Release check" group of 12 cases in a throwaway git repo with a `v1.5.1` tag: a docs-only change passes with no cards; 1.6.0 with notes and cards passes; no card, only Also new, the template's card left as it was, no "Preview cards", cards for another version, no version line and no cards file each fail; a 1.6.1 hotfix fails with 1.6.0's cards or no card, and passes with one card for 1.6.1.

## What was left out, and why

- Nothing in `lib/`. The cards file, its version line and the 1.6 cards are Parts G and C's.
- The card limits (four cards, about 30 and 90 characters, five Also new lines) aren't checked in the notes. Part C's test checks them on the app's cards, which are what people see (D3).

## Schema changes

None.

## Decisions made along the way

- **D1.** A card in the notes is a `### ` heading under "Preview cards" other than "Also new" and other than one still in the template's angle brackets. Also new alone isn't a card, so a fixes-only release needs a real card, the one-card window (Decided 23). Default, waiting on Caleb.
- **D2.** The check reads the cards' version from the `const whatsNewVersion = 'X.Y.Z';` line the plan names for Part D. If Part G's note names it differently, this part follows with a one-line change to `CARDS_VERSION`. Default, waiting on Caleb.
- **D3.** The notes' cards aren't held to the card limits; the app's are, by Part C's test. Default, waiting on Caleb.
- **D4.** "Before submitting" gains a line to open the preview on the TestFlight build (Settings, What's new) and check it matches the notes. Default, waiting on Caleb.
- **D5.** The check finds a section by its whole heading line, so `## What's new` and `## Preview cards` must each be a line of their own, as the template writes them. Before, "What's new" was found anywhere in the text. 1.5.0's and 1.5.1's notes already read that way. Default.

## Names added or changed

None. No table, server function or push kind, so `docs/names.json` doesn't change.

## For the other parts

- **Part G and Part C:** the release check reads `lib/features/whats_new/release_cards.dart` for a line `const whatsNewVersion = '1.6.0';` (top level, single quotes, full `X.Y.Z`). 1.6.0's release fails until that file is in `dev` with that line.
- **The check runs only on pull requests into `main`,** so this changes nothing on `dev`. A hotfix cut from `main` before 1.6.0 ships still runs `main`'s old check; this one reaches `main` with 1.6.0.
- **Left for the close, outside this part's files:** `.claude/skills/ship-check/SKILL.md` (item 6) and the comment at the top of `.github/workflows/release.yml` describe the release check without the cards. Neither is wrong, but each could gain "and its preview cards".

## Known bugs and rough edges

None known.

## Done-when checks

- **15.** Passed. `python3 scripts/selftest.py`, "Release check": a release with no "Preview cards", with no card, and a hotfix with no card fail; app cards for another version, or none, fail; a release and a hotfix with both pass.

## Phone steps

None: docs and scripts only. The release prep for 1.6.0 is the first real run: `python3 scripts/release.py check` on the release pull request.

## Checks

- `python3 scripts/selftest.py`: 140 of 140 passed (12 new).
- `python3 scripts/check_all.py`: clean.
- `python3 scripts/release.py check` on this branch: reports, as it should, that `dev` isn't a ready release (1.5.1 is already tagged, and now also no "Preview cards" in 1.5.1's notes and no cards file).
- No Dart changed, so no `flutter analyze` or `flutter test` run here; GitHub CI runs the full suites.
