# Hand-off

The one file a new chat reads first. `/handoff` rewrites it at the end of every sprint. It stays short: where things stand and what is next.

## Where things stand

- **Sprint 17.6 · roundsapp.net for the stores is built and live** (Dec 10 to 11). Plan `docs/sprints/sprint-17.6-plan.md`, note `docs/sprints/sprint-17.6.md`, Caleb's checks `docs/sprints/sprint-17.6-phone-steps.md`.
  - **The site** (`web/`, served by Cloudflare Pages from `main`): the redesigned home page and the privacy, terms, help, delete-account and child-safety pages (`web/README.md` lists each), a 404, one header and footer everywhere, `noindex` on invite and sign-in paths. Parts A (PRs 75, 76) and B (PRs 77, 78) went into `main` with no release and were brought back into `dev`.
  - **In the app** (Part C, PR 74, in `dev`): Settings' Privacy policy row. It ships with the next release.
  - **Waiting:** the live checks (cloud threads can't reach roundsapp.net), the store badge files (`web/README.md`, Store buttons), and App Store Connect's Privacy Policy and Support URLs, which change only with the next iOS version. Play Console's privacy policy already points at `roundsapp.net/privacy`.
- **Sprint 17 · One-off events and guests is built and merged into `dev`** (PR 66, Dec 13). It carries Delete group (PR 68) and PR 81's fixes from the Dec 11 to 13 walk-through: a one-off's Copy invite link, no "Answer as someone else", Android opening `rounds://e`, and no Settings tab in a one-off (the profile circle opens Your profile, with Mute and Leave). Its note is `docs/sprints/sprint-17.md` and its phone steps `docs/sprints/sprint-17-phone-steps.md`; its open questions and decisions are in `docs/handoff/`. It ships with the next release.
  - **Open, for Caleb to think about later:** someone with no group who leaves their last one-off lands on the sign-up screen "Last step: find your crew". A plan for a "Nothing here yet" screen (`nothing-here-yet-plan.md` in the project's files) needs a board first. Not decided.
- **Sprint 17.5 · Android:** Rounds 1.5.1 (PR 67, tag `v1.5.1`) is on Google Play's closed test, which needs 12 testers opted in for 14 days before production. App Links are in `dev` (PR 72) and on the site (PR 73); the app half ships with the next Android build. Part B (an Android build in CI) can start now that PR 66 is merged.
- **Releases:** 1.5.0 (tag `v1.5.0`, Dec 9) went to App Review and TestFlight; 1.5.1 is the first Play build. `main` also holds unreleased 16.7 and the `/sprint` rework since PR 69's "Update branch" (Dec 10), so the Release check fails on web-only pull requests into `main` until the next release raises the version. Never press "Update branch" on a bring-back pull request.
- **How sprints run** (from Sprint 18, PR 65): the coordinator writes the plan, Caleb approves it, threads build its parts with `/sprint <n> <part>`, and one thread closes it. Sprint 18's plan (the website's create flow) is approved for Builds 1 to 8. Builds 9 to 13 (Dec 12: a web guest's answer follows them into a new app account) wait for Caleb's approval. The plan is in the project's files (`sprint-18-plan.md`); its first part commits it here.
- **Waiting on Caleb's phone steps:** Sprints 6 to 16.7, 17 and 17.6. Marking each done, and its tag, is Caleb's.
- **Environments** (`docs/RELEASES.md`): staging `staging-dev` follows `dev`; live changes only with a release merged into `main`. Never `supabase db push` to either. Tags come from GitHub workflows only.
- **The domain is `roundsapp.net`** (Cloudflare). Sign-in email goes through Resend on `mail.roundsapp.net`; Turnstile is on live.
- **Last sprint note:** `docs/sprints/sprint-17.6.md`. The one before in `dev` is `docs/sprints/sprint-16.7.md`.

## Next three tasks

1. **Sprint 17.6's checks** (Caleb): `docs/sprints/sprint-17.6-phone-steps.md`, starting with the one live `curl` loop on the Mac. If a page answers with a redirect, a thread moves it to a `.html` file.
2. **Sprint 18's amended plan** (Caleb): approve Builds 9 to 13 and Done when 5 to 8. Then Sprint 18's parts and Sprint 17.5's Part B start, each from its plan.
3. **The next iOS version:** set App Store Connect's Privacy Policy URL to `https://roundsapp.net/privacy` and Support URL to `https://roundsapp.net/help`; once the App Store link is public, fill in `APP_STORE_URL` in `web/js/site.js` and add Apple's badge.

## The rest of the hand-off

- `docs/handoff/open-questions.md`: questions earlier sprints left for Caleb.
- `docs/handoff/decisions.md`: decisions a later sprint must know that aren't in the plan yet.
- `docs/handoff/for-source-docs.md`: what to carry back to the claude.ai docs.
