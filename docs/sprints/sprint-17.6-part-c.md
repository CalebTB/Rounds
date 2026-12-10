# Sprint 17.6 · Part C · The Privacy policy row

Built December 10, 2026 on `sprint-17.6/privacy-row`, pull request NN into `dev`. From `docs/sprints/sprint-17.6-plan.md`, Part C.

The close folds this note into `docs/sprints/sprint-17.6.md`. Keep it short and factual.

## What was built

- **Builds line 11.** Settings' links group now reads Help and contact, Privacy policy, Terms. Privacy policy opens `<WEB_BASE>/privacy` in the phone's browser; the old "Terms and privacy" row reads "Terms" and still opens `<WEB_BASE>/terms`. Both stay hidden while `WEB_BASE` is empty, as Terms was (Sprint 11, decision 1), and a page that can't open shows the same "Couldn't open that." toast with Retry.
- `AppConfig.privacyPage`, beside `termsPage`, is the one place the `/privacy` path is written.
- `settingsLinksProvider` gives `SettingsLinks` (help address, privacy page, terms page), a named record type the test harness now uses too.
- Board: `MvpSettings` (and its dark twin), whose Terms and privacy row the two rows replace. No board draws the split; the plan's line 11 is the source.

## What was left out, and why

- The web pages themselves (`/privacy`, `/terms` with its link to `/privacy` at the top): Part A, on `hotfix/site-pages`.
- Welcome's and the invite sheet's "By continuing you agree to the Terms and Privacy Policy." line still opens `/terms`. The plan gives Part C only the Settings rows, and `/terms` links `/privacy` at its top once Part A is live.

## Schema changes

None.

## Decisions made along the way

- **C1** (default, waiting on Caleb). The Privacy policy row uses the same page icon as Terms (`AppIcons.document`). The icon set in `assets/icons/` has no lock or shield, and a new icon would need a board. If Caleb wants a different icon, it's drawn on the canvas first and then added here.
- **C2** (default, waiting on Caleb). Privacy policy sits above Terms, under Help and contact: the policy is the page both stores point at.
- **C3** (default). The string key `settingsTerms` keeps its name and changes its words to "Terms"; the new row is `settingsPrivacy`, "Privacy policy". `docs/plan/screen-build-notes.md` still says "Terms and privacy are one row"; the approved plan wins for this sprint, and the close carries the change back (`docs/handoff/for-source-docs.md`).

## Names added or changed

None in `docs/names.json`: no table, server function or tab changed. Strings: `settingsPrivacy` added; `settingsTerms` now reads "Terms".

## For the other parts

- Part A: this row opens `/privacy`, exactly that path, no trailing slash. Cloudflare Pages serves `web/privacy/index.html` there.
- The close: this is an app change, so it reaches friends only with the next release from `dev`. Until then today's app shows "Terms and privacy" opening `/terms`.

## Known bugs and rough edges

- Two rows in a row with the same icon (C1).

## Done-when checks

- **8. In a debug build, Settings' Privacy policy row opens `/privacy`.** Covered by `settings_prefs_test.dart` ("Help writes an email, Privacy policy and Terms open their pages") with stand-in links; on a phone it's the phone step below. Not run on a phone.

## Phone steps

1. Build a debug build with `WEB_BASE=https://roundsapp.net` in `.env.json` (the release builds already have it).
2. Sign in as any test person, open Profile, then Settings, and scroll to the links group.
3. See Help and contact, then Privacy policy, then Terms, each with its page icon.
4. Tap Privacy policy: the phone's browser opens `https://roundsapp.net/privacy`, titled "Privacy policy" (once Part A is live).
5. Back in Rounds, tap Terms: the browser opens `https://roundsapp.net/terms`.
6. At the largest text size, both rows read whole, with no word broken.

## Checks

Run on this branch on Dec 10 with Flutter stable 3.x (Dart 3.14.2):

- `python3 scripts/check_all.py`: names, references, Dart (1,548 files), release guards and push words all clean.
- `flutter analyze`: no issues.
- `flutter test test/features/settings/`: 78 passed. The full suite runs in CI on the pull request.
- Database tests: not run, no migration.
- `lib/l10n/generated/` regenerated for the two strings only; the generator's header is kept as committed.
