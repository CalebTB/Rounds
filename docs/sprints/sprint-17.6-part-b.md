# Sprint 17.6 · Part B · The home page and the site's look

Built December 10, 2026 on `hotfix/site-home`, cut from `main` after Part A (PR 75): PR 77 into `main` and PR 78, the same commit, into `dev`, both merged Dec 11. From `docs/sprints/sprint-17.6-plan.md`, Part B.

The close folds this note into `docs/sprints/sprint-17.6.md`. Keep it short and factual.

## What was built

- **Builds line 6.** `/` is the Rounds Website preview's home view: the hero (the logo's circles spin and meet, the sample phone arrives and its cards cascade, the holiday party takes an RSVP), What's inside (six features, each acting out its scene once as it scrolls in), the facts strip, Built for the same people, and the closing cover. Source: `artifacts/rounds-website/site-latest/` in project files, boards `SiteHome` and `SiteHomePhone`.
- Headlines use the app's type (the system font, heavy). Bricolage Grotesque sets only the wordmark, from `web/fonts/`; no Google Fonts.
- The hero plays once a visit (`sessionStorage`); coming back in the same visit, it starts at rest. With Reduce Motion nothing moves: every animation and transition is off, and the scenes, the scroll motion and the pointer lean don't run.
- **Builds line 7.** Every page has one header (the wordmark, back to `/`, and Help) and one footer (Help, Privacy, Terms, Child safety, Delete your account, © 2026 Caleb Byers). `/privacy`, `/terms`, `/help`, `/delete-account`, `/child-safety` and the 404 take the home page's type and colours (`css/doc.css`), with their words unchanged. `/join` and `/auth` keep their look and take the footer in place of their "Terms · Privacy" line.
- **Builds line 8.** Store buttons: Apple's and Google's badges, each shown only once its link is public, from one file the pages share (`web/js/site.js`: `APP_STORE_URL`, `PLAY_STORE_URL`, `PLAY_PUBLIC`). Google's trademark line shows in the footer with its badge. `/join` now reads its two store links from there too; its behaviour is unchanged.
- The home page's `og:image` (Part A's `og-image.png`), with its size and `summary_large_image`.
- `web/README.md` lists the new files and how to turn each store button on.

## What was left out, and why

- Create an event, the One-offs band and its nav link, the sample invite and confetti: Sprint 18. The birthday scene pops its date without the confetti.
- **The badge files themselves.** This build's container can't reach Apple's or Google's badge downloads, and a badge must be the official file, unaltered. Neither store link is public yet (`APP_STORE_URL` is still the placeholder, and Play is in closed testing), so neither badge shows today. Until a badge's file is in `web/badges/`, its button stays hidden even with its link filled in. The steps are in `web/README.md`, Store buttons.

## Schema changes

None.

## Decisions made along the way

- **B1** (default). With no store button showing, the hero's one button is "See what's inside", in plum, and the line under it reads "The app is on its way to iPhone and Android." With a store badge showing, that button turns quiet and the line names only the store still to come.
- **B2** (default). The header's nav is What's inside (on the home page, wide screens only) and Help, in place of the preview's One-offs and Create an event.
- **B3** (default). The demos (RSVP, Claim, Pay, Nudge) moved from the preview's `main.js` into `web/js/home.js`; the preview's routing, store and event views stay out.
- **B4** (default). The closing wordmark shrinks to fit its column at the largest text size (`30cqi`), where the preview's let it run off the screen.

## Names added or changed

None in `docs/names.json`: no table, server function or tab.

## Done-when checks

- **1.** Checked locally (a static server over `web/`, Chromium) at 360 and 1280 wide, light and dark, and at 175% zoom on a 390-wide phone: every page answers, nothing scrolls sideways, no console errors and no failed requests. Live over https: at the close, from a machine that can reach roundsapp.net.
- **6.** Neither button shows today. With a stand-in link and file for each, both showed, each pointing at its store, and the "on its way" lines and the trademark line changed with them.

## Checks

- `python3 scripts/check_all.py`: names, references, Dart, release guards and push words all clean.
- No app change, so no Flutter tests.
