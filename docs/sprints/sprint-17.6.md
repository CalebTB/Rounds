# Sprint 17.6 · roundsapp.net for the stores

Dates: December 10 to 11, 2026. Status: built and live; waiting on Caleb's checks (`docs/sprints/sprint-17.6-phone-steps.md`). Marking it done is Caleb's.

Plan: `docs/sprints/sprint-17.6-plan.md`, approved by Caleb on December 10, 2026. Website only, so Parts A and B went into `main` on `hotfix/` branches with no release, version or tag, each brought back into `dev` with the same commit. Parts:

- **A · The pages and their words:** `hotfix/site-pages`, PR 75 into `main` (merged Dec 10), PR 76 back into `dev` (merged Dec 10). No part note; its PR has the detail.
- **B · The home page and the site's look:** `hotfix/site-home`, PR 77 into `main` (merged Dec 11), PR 78 back into `dev` (merged Dec 11). Note: `docs/sprints/sprint-17.6-part-b.md`.
- **C · The Privacy policy row:** `sprint-17.6/privacy-row`, PR 74 into `dev` (merged Dec 10). Note: `docs/sprints/sprint-17.6-part-c.md`.
- **Close:** `sprint-17.6/close`, into `dev`.

## What was built

The website has no board except the home page; the other pages take its header, footer, type and colours.

- **`/privacy` (A):** the privacy policy on its own page, titled "Privacy policy": the app, the website and web guests, Cloudflare, Turnstile, link previews showing an event's name, the minimum age of 18, withdrawing consent, how data is kept safe, 7-day backups and logs (Supabase Pro), and "Last changed".
- **`/terms` (A):** the terms of use alone, with `/privacy` and `/child-safety` linked at the top.
- **`/help` (A):** help@roundsapp.net with a 2-day reply time, six common questions, and links to every page.
- **`/delete-account` (A):** names the app as both stores list it; Sign in with Apple disconnected; backups; what a web guest does; removing a photo or pay details without deleting the account.
- **`_headers`, `robots.txt`, `404.html`, favicon, touch icon, `og-image.png` (A):** `noindex` on `/join/*`, `/e/*`, `/auth` and `/ics/*`; a real 404.
- **`/` (B):** the Rounds Website preview's home view (boards `SiteHome`, `SiteHomePhone`): the hero's starting-up animation and live sample phone, What's inside with its six scenes, the facts strip, Built for the same people, the closing cover. Headlines in the app's type; Bricolage Grotesque for the wordmark only, self-hosted. The hero plays once a visit; with Reduce Motion nothing moves. `og:image` set.
- **One header and one footer (B)** on every page; `/child-safety` and the 404 restyled with their words unchanged; `/join` and `/auth` keep their look and take the footer.
- **Store buttons (B):** Apple's and Google's badges from one file, `web/js/site.js`, each shown only once its link is public. `/join` reads its store links from there too.
- **In the app (C):** Settings reads Help and contact, Privacy policy (`/privacy`), Terms (`/terms`). It reaches people with the next release from `dev`.

## What was left out, and why

- Create an event, the host's page, Your events, the One-offs band and confetti: Sprint 18, as planned. The guest page `/e/`: Sprint 17, live with v2.
- **The official badge files** (B). The cloud containers can't reach Apple's or Google's badge downloads, and a badge must be the unaltered original. Neither link is public yet, so nothing is missing on the page; each button stays hidden until its file is in `web/badges/` (`web/README.md`, Store buttons).
- Welcome's and the invite sheet's "Terms and Privacy Policy" line still opens `/terms` (C), which links `/privacy` at its top.

## Schema changes

None.

## Decisions made along the way

- **A (Caleb, Dec 10):** the four pages' wording approved as drafted, the 2-day reply time included.
- **B1** (default): with no store button showing, the hero's one button is "See what's inside", in plum, over "The app is on its way to iPhone and Android."
- **B2** (default): the header's nav is What's inside (home, wide screens) and Help.
- **B3** (default): the demos moved from the preview's `main.js` to `web/js/home.js`; the preview's routing and event views stay out.
- **B4** (default): the closing wordmark shrinks to fit its column at the largest text size.
- **C1, C2** (Caleb, Dec 10: keep both): the Privacy policy row uses the page icon, and sits above Terms.
- **C3** (default): the `settingsTerms` key keeps its name and reads "Terms"; the new row is `settingsPrivacy`.

## Names added or changed

None in `docs/names.json`. Strings: `settingsPrivacy` added, `settingsTerms` reads "Terms" (C).

## Known bugs and rough edges

- The badge files (above).
- `main` holds unreleased app changes since PR 69 (Dec 10), so the Release check fails on every web-only pull request into `main` until the next release raises the version. PRs 75 and 77 failed it for that reason only.
- Two Settings rows in a row with the same icon (C1).

## Done-when checks

1. **Every page answers 200 over https with no redirect, on a phone and a laptop, light and dark, at the largest text size.** Not run live: cloud threads can't reach roundsapp.net. Locally (Chromium, static server) every page rendered at 360 and 1280 wide, light and dark, and at 175% zoom, with no sideways scrolling and no errors (A, B). The live check is phone step 1.
2. **`/privacy` is titled "Privacy policy" and covers Builds line 1.** Passed: checked against the line before PR 75.
3. **Caleb read and approved the four pages' words.** Passed, Dec 10.
4. **The two `.well-known` files still answer 200 as JSON, unchanged.** Unchanged in the repo (neither PR touched them). Live: phone step 1.
5. **`curl -I` on a `/join/` link shows `X-Robots-Tag: noindex`.** In `_headers`. Live: phone step 1.
6. **Each store button opens its store page, and neither shows before its link is public.** Neither shows today (passed for "neither shows"). With stand-in links and files, both showed with their store links (B). Opening a real store page waits on a public link and the badge file.
7. **The store fields.** Play Console's privacy policy is `/privacy` (Caleb, Dec 10). App Store Connect's Privacy Policy URL and Support URL can only change with the next iOS version: not done yet.
8. **Settings' Privacy policy row opens `/privacy` in a debug build.** Covered by `settings_prefs_test.dart` (C). On a phone: phone step 4.

## Where the next sprint picks up

1. Caleb's checks for this sprint: `docs/sprints/sprint-17.6-phone-steps.md`.
2. Sprint 17's PR 66 into `dev`; then Sprint 18 (the website's create flow, plan approved Dec 10) and Sprint 17.5's Part B can start.
3. With the next iOS version: App Store Connect's Privacy Policy URL to `/privacy` and Support URL to `/help`.
