# Sprint 17.6 · roundsapp.net for the stores · the plan

Approved by Caleb on December 10, 2026.

Written in the "Plan the Rounds website launch" thread on Dec 10, 2026, from Caleb's ask (the Rounds Website taken to roundsapp.net, and every page the App Store and Google Play releases need), `web/` on `main` (2465b91), PR 66, and `site-pages-inventory.md` beside this file. It has no entry in `docs/plan/sprint-plan.md`: this plan is the entry. It takes the home page out of Sprint 18 and builds it now; Sprint 18 keeps everything with data.

## The sprint

**Goal:** roundsapp.net has every page Apple and Google ask for, each in its own place, and the redesigned home page, live before Rounds applies for Play production.

**Needs first:** nothing. It is website-only, so it merges into `main` with no release, no version change and no tag (`docs/RELEASES.md`), and goes live about a minute after.

**Screens:** `SiteHome` and `SiteHomePhone` (`design/INDEX.md`, Sprint 18; the Rounds Website preview is the source). The other pages have no board: they take the home page's header, footer, type and colours.

**Builds**

1. `/privacy`: the privacy policy on its own page, titled "Privacy policy". It names Rounds as both stores list it (Rounds; Rounds: Plans with Friends), Caleb Byers as the developer and help@roundsapp.net as the privacy contact. It keeps everything `/terms` says today about the app, and adds: the website and web guests (name, answer, plus-ones, a token in their browser, their network address counted for limits, Turnstile), Cloudflare hosting the site, that an event's link preview shows its name to anyone the link is sent to (Sprint 18), the minimum age, how to withdraw consent (delete the account, or email), how data is kept safe (encrypted connections, access rules on every table), backups and how long they last, and "Last changed" with the date.
2. `/terms`: the terms of use on their own page. Who may use Rounds (the minimum age), being decent and zero tolerance, Report and Block and the 24-hour reading, Rounds never moves money, as-is, removing accounts that break the terms, changes to the terms, contact. Links to `/privacy` and `/child-safety` at the top.
3. `/help`: help and contact. help@roundsapp.net with a reply time, a short list of questions (the sign-in code didn't arrive; joining a group; leaving a group; reporting or blocking someone; deleting the account; getting Rounds on iPhone and Android), and links to every other page.
4. `/delete-account`: names the app as both stores list it, keeps the in-app steps and the 7-day email path, adds that Sign in with Apple is disconnected, how long backups hold data, what a web guest does to have their answer removed (ask the host, or email), and that a photo and pay details can be removed in the app without deleting the account.
5. `/child-safety`: unchanged words, in the site's look.
6. The home page, `/`: the redesign's home view (hero, What's inside, Built for the same people, the closing cover), with its motion. Its Create an event buttons and the One-offs band and nav link stay out until Sprint 18; in their place, the store buttons. Headlines use the app's type, Bricolage Grotesque only for the wordmark, self-hosted from `web/fonts/` (no Google Fonts). The hero plays once a visit. Confetti stays out until Sprint 18.
7. Every page shares one header (wordmark to `/`) and one footer: Help, Privacy, Terms, Child safety, Delete your account, © Caleb Byers. `/join` and `/auth` get the footer too.
8. Store buttons: Apple's "Download on the App Store" and Google's "Get it on Google Play" badges, official and unaltered, with Google's trademark line. Each is shown only once its link is public: the App Store one when `APP_STORE_URL` is filled in, the Play one when Rounds reaches production. One constant each, in one file the pages share.
9. `_headers`: `X-Robots-Tag: noindex` on `/join/*`, `/e/*`, `/auth` and `/ics/*`. Plus `robots.txt`, a 404 page, a favicon and touch icon, and an `og:image` for the home page.
10. `web/README.md` lists every page and the store fields that point at it.
11. In the app, Settings gets a "Privacy policy" row opening `<WEB_BASE>/privacy`, and the old row reads "Terms". Ships with the next app release.

**Tables:** none.

**Motions:** the website's own (the hero's starting-up animation, sections settling on scroll, the feature scenes), from the preview, on the design system's tokens. Reduce Motion: nothing moves.

**Not yet:** Create an event, the host's page, Your events, the One-offs band and confetti (Sprint 18). The guest page `/e/` (Sprint 17, live with v2). Analytics: none, so no cookie banner.

**Done when**

1. `/`, `/privacy`, `/terms`, `/help`, `/delete-account` and `/child-safety` each answer 200 over https with no redirect, on a phone and a laptop, light and dark, at the largest text size.
2. `/privacy` is titled "Privacy policy" and covers every point in Builds line 1.
3. Caleb has read `/privacy`, `/terms`, `/help` and `/delete-account` and said yes to their words before they merge.
4. `/.well-known/apple-app-site-association` and `/.well-known/assetlinks.json` still answer 200 as `application/json`, unchanged.
5. `curl -I` on a `/join/` link shows `X-Robots-Tag: noindex`.
6. Each store button opens its store page, and neither shows before its link is public.
7. Caleb has changed the store fields: Play Console privacy policy to `/privacy`; App Store Connect privacy policy to `/privacy` and Support URL to `/help`.
8. In a debug build, Settings' Privacy policy row opens `/privacy`.

## Decided

- Dec 10 (Caleb approved): privacy gets its own page. Google asks for a document clearly labelled as a privacy policy, and a page titled "Terms and privacy" is a judgment call for their reviewers.
- Dec 10 (Caleb approved): the minimum age is **18**, matching the Play Console's target audience (18 and over). A lower age would bring Google's teen rules.
- Dec 10 (Caleb): the home page goes live now, without the create flow. Built in this sprint rather than Sprint 18.
- Dec 10 (Caleb approved): no analytics and no Google Fonts, so the site sets no cookies and needs no banner.
- Dec 10 (Caleb approved): governing law and a mailing address stay off the terms unless Caleb asks for them.
- Dec 6 (Caleb, from Sprint 18's entry): the website uses the app's type; Bricolage Grotesque is for the wordmark only. The hero plays once a visit; confetti shows once, when an event's link is made (so not on this home page).

## Parts

| Part | What it builds | Branch | Starts after | Done when lines |
| --- | --- | --- | --- | --- |
| A | The pages and their words | `hotfix/site-pages`, from `main`, PR into `main`, then the same commits into `dev` | nothing | 2, 3, 4, 5 |
| B | The home page and the site's look | `hotfix/site-home`, from `main` after A | A merged into `main` | 1, 6 |
| C | The Privacy policy row in the app | `sprint-17.6/privacy-row`, from `dev`, PR into `dev` | nothing | 8 |
| Close | Every URL checked live, the store fields, the note | done by B's thread | A, B and C merged | 1, 7 |

### Part A · The pages and their words

- **Builds:** lines 1 to 4, 9 and 10.
- **Owns:** `web/privacy/`, `web/terms/`, `web/help/`, `web/delete-account/`, `web/_headers`, `web/robots.txt`, `web/404.html`, `web/README.md`.
- **Leaves alone:** `web/index.html`, `web/join/`, `web/auth.html`, `web/child-safety/` (Part B restyles them).
- **Gives the other parts:** the page paths, which Part C's row and the stores use.
- **Done when:** 2 to 5.
- **Notes:** plain styling as today, so the words can merge first. Before opening the PR, post the four pages' text to Caleb and wait for his yes (line 3): legal text speaks for him. Mark in the draft every line that is a promise (reply times, the 7 days, backups, the age). Check `supabase/` for the real backup and log retention before writing them. After `main`, open a second PR with the same commits into `dev`, as PRs 72 and 73 did, so the next release keeps them. Never press Update branch on a bring-back PR.

### Part B · The home page and the site's look

- **Builds:** lines 5 to 8.
- **Screens and boards:** `SiteHome`, `SiteHomePhone`; source files `artifacts/rounds-website/site-latest/` in project files (identical to the Rounds Website artifact on Dec 10).
- **Owns:** `web/index.html`, `web/css/`, `web/js/` (home only: `motion.js`, `dom.js`, a small `site.js` for the store links), `web/child-safety/` styling, the footer in `web/join/` and `web/auth.html`.
- **Leaves alone:** the words Part A wrote; `create.js`, `host.js`, `invite.js`, `store.js`, `confetti.js` from the preview (Sprint 18).
- **Done when:** 1 and 6.
- **Notes:** the preview's views are hash routes in one file; take the home view only. Keep `web/join/` working (it's live, and the README's checks still pass). Bring back the second PR into `dev` as in Part A.

### Part C · The Privacy policy row

- **Builds:** line 11.
- **Owns:** the Settings rows, `AppConfig`'s web links, the strings for "Terms" and "Privacy policy".
- **Done when:** 8.
- **Notes:** an app change, so it waits for the next release from `dev`. Until then `/terms` links to `/privacy` at its top, which keeps the policy one tap away in today's app.

### Close

B's thread, once A, B and C are merged:

- every URL in line 1 and the two `.well-known` files checked live with `curl -I`;
- Caleb's store field changes (line 7), with the exact fields written out for him;
- the sprint note `docs/sprints/sprint-17.6.md` and `/handoff`.
