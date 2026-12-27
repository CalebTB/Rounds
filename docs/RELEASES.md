# Sprints, releases and tags

How work moves from a sprint branch to people's phones, and how each step is marked in git. Set up Dec 6, 2026. Everything here runs on GitHub: two workflows make the tags, and one check stops a release that isn't ready.

## The short version

```
sprint-16/<topic> ──PR──▶ dev ──(sprint done)──▶ tag sprint-16      (you run "Tag a sprint")
sprint-17/<topic> ──PR──▶ dev ──(sprint done)──▶ tag sprint-17
                             │
                             └──PR "Release v2.0.0"──▶ main ──▶ tag v2.0.0 + GitHub Release   (automatic)
                                                        ▲
hotfix/<topic> (cut from main) ──PR──▶ main ──▶ tag v2.0.1 ──▶ PR "Bring v2.0.1 back into dev"   (automatic)
```

- **`dev`** is where sprint work lands. A merge into `dev` changes nothing for users.
- **`main`** is the release branch. A merge into `main` that changes the app is a release.
- **Two kinds of tag**, both made by GitHub, never by hand: `sprint-<n>` on `dev` when you mark a sprint done, and `v<X.Y.Z>` on `main` for every release.

## Tags

| Tag | Example | Goes on | Made by | When |
| --- | --- | --- | --- | --- |
| `sprint-<n>` | `sprint-16`, `sprint-15.5` | The sprint's last commit on `dev` | You, with the "Tag a sprint" workflow | After you mark the sprint done, once its "Done when" list passed on real phones |
| `v<X.Y.Z>` | `v2.0.0` | The merge commit on `main` | The "Release" workflow, by itself | When a merge into `main` changes the app |

- A tag is made once and never moved. If one is wrong, say so in the next sprint note or release notes, don't move the tag.
- Each `v` tag also gets a page under the repo's Releases, with its notes and the pull requests in it.
- Claude never creates, moves, deletes or pushes a tag. Tags come only from the two workflows.

## Version numbers

The version lives in one place, `pubspec.yaml`: `version: X.Y.Z+N`.

| Part | Means | Goes up when | Example |
| --- | --- | --- | --- |
| `X` major | The roadmap version | A roadmap version ships | v2's one big release: `2.0.0` |
| `Y` minor | A release inside it | A release adds something people can use | v3's smaller releases: `3.0.0`, `3.1.0`, `3.2.0` |
| `Z` patch | Fixes only | A release only fixes things, including a hotfix | `2.0.1` |
| `N` build | The upload number | Every release, by 1. Never reused, never lowered | `2.0.0+14` |

- The version shown in the App Store is `X.Y.Z`; App Store Connect needs `N` higher on every upload.
- **App Review rejects a build:** fix it, raise the patch and the build (`1.0.0+1` to `1.0.1+2`) and release again. One tag is always one build.
- Raising `min_app_version_ios` in `app_config` (live) makes older versions show "Update required". Raise it only when a release must replace the old one, such as a database change old versions can't handle. It's a live step, noted under "Before submitting" in the release notes.

## What counts as a release

A merge into `main` is a release when it changes anything the app ships: `lib/`, `ios/`, `android/`, `assets/`, `supabase/`, `pubspec.yaml` and the like.

It is **not** a release when it only changes the website (`web/`, which publishes from `main` by itself), `docs/`, `design/`, tests, `scripts/`, `.github/`, `.claude/` or top-level Markdown files. Those merge into `main` with no version change and no tag. The list is in `scripts/release.py`.

## A sprint, step by step

1. The coordinator writes the sprint's plan and you approve it. Each part's thread cuts `sprint-<n>/<topic>` from `dev`, builds, pushes, and opens a pull request into `dev` (`--base dev`). A sprint can have several.
2. You merge them. CI must be green.
3. The sprint ends with `/sprint <n> close`, which runs `/handoff`: `docs/sprints/` gets the sprint's note and `docs/HANDOFF.md` is rewritten. Merged into `dev` like the rest.
4. You run the sprint's "Done when" list on real phones and mark it done.
5. **You tag it:** Actions → "Tag a sprint" → Run workflow → enter the sprint number (`16`, or `15.5`) → Run. Leave "Commit" empty to tag the newest commit on `dev`, or give a commit if later work has already landed.
   - It refuses if the tag exists, the commit isn't on `dev`, or the sprint's note isn't in that commit.
   - The tag's message is the note's title, such as "Sprint 16 · Multiple groups".

A feature built in pieces instead of sprints (Chat, from Dec 12, 2026) goes through steps 1 to 4 under the piece's name: branches `chat-1/<topic>`, `/sprint chat-1 close`, the note `docs/sprints/chat-1.md`. Step 5 doesn't apply: a piece gets no tag. It reaches people in the next release, and that release's `v<X.Y.Z>` tag marks it.

## A release, step by step

1. **Prepare it on a branch into `dev`.** Ask Claude for "release prep for vX.Y.Z". On `sprint-<n>/release-<X.Y.Z>` it:
   - raises the version and build in `pubspec.yaml`;
   - copies `docs/releases/TEMPLATE.md` to `docs/releases/v<X.Y.Z>.md` and fills it in: "What's new" in plain words for the store, "Preview cards", plus fixes and live steps;
   - writes the preview cards in `lib/features/whats_new/` next to What's new, from the features' boards: up to four cards and an Also new list, their words in the strings file, `whatsNewVersion` set to `X.Y.Z`. It removes the last release's card strings and pictures as it goes, so only this release's cards stay in the app. See "Preview cards" below;
   - runs the tour's pick again on `dev`, as `docs/tour-pick.md` was made (the gates, the marks out of 10, at most nine stops), and replaces that file. If the stops change, it changes their entries in `lib/features/tour/tour_stops.dart`, their strings and their `TourAnchor`s together, and says so in the notes. A stop added doesn't bring the tour back to anyone who has seen it;
   - opens the pull request into `dev`. You merge it.
2. **Open the release pull request**, from `dev` into `main`, titled "Release vX.Y.Z". Claude opens it only when you ask.
3. **"Release check" runs on it.** It fails, and says why, if the app changed and:
   - the version isn't higher than the last release, or the build number isn't;
   - the version is already tagged;
   - `docs/releases/v<X.Y.Z>.md` is missing, has no "What's new", or "What's new" is over the App Store's 4,000 characters;
   - the notes have no "Preview cards" with at least one card, or the app's cards (`whatsNewVersion` in `lib/features/whats_new/release_cards.dart`) are for another version.
4. **Merge it with "Create a merge commit"**, not squash, so `dev` and `main` share their history.
5. **GitHub tags it.** The "Release" workflow tags the merge commit `vX.Y.Z` and publishes the release page with your notes and the list of pull requests since the last release.
6. **Supabase deploys it.** The same merge applies the release's migrations and functions to production. Check that Supabase's check on the merge commit is green before building.
7. **Build and submit from the tag.** Check out `vX.Y.Z`, build, upload to TestFlight, test, paste "What's new" into App Store Connect and submit. The steps are in `docs/app-store/app-store-submission.md`; the release notes' "Before submitting" list is the checklist.

## A hotfix, step by step

For a fix the live app can't wait for.

1. Claude cuts `hotfix/<topic>` from `main`, fixes it, raises the **patch** and the build, writes `docs/releases/v<X.Y.Z>.md` and its preview cards (at least one card, `whatsNewVersion` set to the new version), and opens a pull request into `main` when you ask.
2. "Release check" runs as for any release. You merge.
3. GitHub tags and publishes it, then opens "Bring vX.Y.Z back into dev": a pull request from `main` into `dev`. Merge it, so the next release from `dev` keeps the fix. If it conflicts, Claude resolves it on a branch cut from `dev`.

## Preview cards

Every release shows a What's new preview once after people update, a fixes-only release and a hotfix too, with no opt-out (Caleb, Dec 16, 2026). It is a short deck of drawn cards over a blurred Home, and Settings' What's new row opens it again.

- **Written at release prep,** next to "What's new", for every release and every hotfix: the cards in `lib/features/whats_new/`, and their words under "Preview cards" in the release notes for review.
- **Up to four cards and an Also new list.** A card is a picture of the place the feature lives with a coral ring on the new thing, a title of about 30 characters, a line of about 90, and an optional "where". Also new has up to five smaller lines, each with an icon. A card can be marked iPhone only or Android only.
- **A fixes-only release gets at least one card,** such as one that says what got fixed or smoother: a picture of the place that changed, or of Home when the fixes are all over the app. It shows as the one-card window.
- **Only the newest release's cards are in the app.** Release prep replaces the last release's cards, strings and pictures with the new set. Someone who skipped versions sees only the newest.
- **The release check holds a release** whose notes have no card, or whose app cards are for another version than `pubspec.yaml`'s.

## The database: staging and production

Supabase branching follows the same two git branches (Caleb, Dec 7). Nobody pushes to the live database by hand: it changes when a pull request merges, like the app.

| Supabase | Follows | Changes when | Data |
| --- | --- | --- | --- |
| **staging-dev**, a persistent branch of the Rounds project | `dev` | A pull request merges into `dev` | The seven test people from `supabase/seed.sql`, with the seed's password |
| **Production**, the Rounds project itself | `main` | A release or hotfix merges into `main` | Real people |

- **What a merge deploys:** the migrations in `supabase/migrations/` that the database doesn't have yet, and the edge functions declared in `supabase/config.toml`. On staging, also the settings and seed under `[remotes.staging-dev]`.
- **Production's settings are never changed by a merge.** Auth, email, Sign in with Apple and CAPTCHA are set in the dashboard. `supabase/config.toml` has no entry for production on purpose.
- **A migration reaches staging first.** It merges into `dev` and runs on `staging-dev`; it reaches production only with the release that carries it. A hotfix with a migration goes straight to production, and the pull request back into `dev` brings it to staging.
- **If a deploy fails,** the commit shows Supabase's check in red and the dashboard's Branches page says why. Fix it with a new migration, never by editing a committed one.
- **No preview database per pull request** (Caleb, Dec 7). CI already runs every migration and access test on a local database.
- **Secrets are per branch.** Every function needs its secrets set on `staging-dev` too, or it fails there (only there). The list is under "Staging, before the first test" below.
- **Testing the app against staging:** build with `--dart-define-from-file=.env.staging.json`, a git-ignored file with staging's URL and publishable key, set up like `.env.live.json`.

## The pieces

| File | What it does |
| --- | --- |
| `.github/workflows/release.yml` | "Release check" on every pull request into `main`; on a merge into `main`, the tag, the release page, and the pull request back into `dev` after a hotfix |
| `.github/workflows/sprint-tag.yml` | "Tag a sprint", run by hand from the Actions tab |
| `.github/workflows/update-pull-requests.yml` | After every merge into `dev`, brings the open pull requests into `dev` up to date with it. See "Keeping open pull requests up to date" below |
| `scripts/update_pull_requests.py` | Decides which pull requests that is, and updates them. See what it would do with `GITHUB_REPOSITORY=CalebTB/Rounds python3 scripts/update_pull_requests.py --dry-run` |
| `scripts/release.py` | Decides whether a change is a release and checks it is ready, its preview cards included. Run it locally with `python3 scripts/release.py check` |
| `docs/releases/` | One notes file per release, from `docs/releases/TEMPLATE.md` |

## Keeping open pull requests up to date

`dev` takes a pull request only when its branch has everything already on `dev`. After each merge into `dev`, GitHub presses "Update branch" on the others by itself (Caleb, Dec 24, 2026), and their checks run again.

It leaves these alone, and the run's summary under Actions says why for each:

- **Anything that brings `main` back into `dev`:** a pull request from `main`, or from a branch holding a commit of `main` that `dev` doesn't have yet. Never press "Update branch" on one of these by hand either.
- **Hotfixes and anything into `main`,** so unreleased work can't ride along to users.
- **Drafts.** One marked ready is updated at the next merge.
- **Conflicts with `dev`,** which someone has to resolve on the branch.
- **Pull requests from forks.**

An update adds a commit to the branch on GitHub, so before pushing more to it, fetch and merge it first: `git pull --no-rebase`.

## One-time settings on GitHub

All in the repo's Settings. The first two are worth doing, though nothing works worse without them. The third is what turns on the updates above.

1. **Let the workflow open the pull request back into `dev`:** Actions → General → Workflow permissions → tick "Allow GitHub Actions to create and approve pull requests". Without it, the workflow leaves a warning and you open that pull request yourself.
2. **Keep tags from being moved or deleted:** Rules → Rulesets → New tag ruleset. Target tags matching `v*` and `sprint-*`, turn on "Restrict updates" and "Restrict deletions", and leave "Restrict creations" off so the workflows can still make them.
3. **Let the workflow update pull requests:** make a fine-grained token under your GitHub settings → Developer settings → Personal access tokens, for this repo only, with "Contents" and "Pull requests" set to read and write. Save it here under Secrets and variables → Actions as `UPDATE_BRANCHES_TOKEN`. Without it nothing is updated and "Update branch" is pressed by hand, as before. A workflow's own token won't do: GitHub holds the checks on its pushes until someone approves them. When the token expires, the workflow fails and says so; make a new one and save it under the same name.

## One-time settings on Supabase

1. **Make staging-dev follow `dev`:** Rounds → Branches → staging-dev → make it persistent, with `dev` as its git branch.
2. **The GitHub integration** (Project Settings → Integrations → GitHub, already linked to this repo): production from `main`, working directory `.`, "Deploy to production" on, "Automatic branching" off.
3. **Staging's test people** keep the seed's password (Caleb, Dec 23), so staging isn't private: keep real people's details off it. The SQL under "Staging, before the first test" sets a private one if that changes.

### Staging, before the first test

Set by hand on `staging-dev` and on the Mac. A merge into `dev` sets none of it, and making or resetting the branch means going through it again. No secret goes in the repo or in a chat; a Turnstile site key is public.

| What | Where | Without it |
| --- | --- | --- |
| A **"Rounds staging" Turnstile widget** of its own, allowing `rounds-5v4.pages.dev` (which covers the `dev` preview) | Cloudflare, Turnstile | Staging and live share one widget, and staging's failures show up on live's |
| That widget's **secret** for sign-in | Authentication, Attack Protection | Every email-code and password sign-in fails with `captcha_failed`; Sign in with Apple still works, so it is easy to miss |
| `TURNSTILE_SECRET_KEY` (the same secret), `RESEND_API_KEY`, `WEB_BASE` = `https://roundsapp.net,https://dev.rounds-5v4.pages.dev` | Edge Functions, Secrets. Set once, every function reads them | `guest` and `host` refuse every answer, every new event and every emailed code |
| `SEND_PUSH_SECRET`, `FIREBASE_SERVICE_ACCOUNT`, and the Vault secrets `send_push_url` and `send_push_secret`, with staging's own address in the first | Edge Functions, Secrets; then the SQL editor. Steps in `supabase/functions/send-push/README.md` | No push arrives from staging |
| The four `APPLE_` secrets, only to test deleting an account made with Apple | Edge Functions, Secrets. Steps in `supabase/functions/apple-revoke/README.md` | Apple's token isn't revoked |
| `GEOAPIFY_API_KEY`, the key of Rounds' free Geoapify account (places-1). On live too, before 2.0 ships | Edge Functions, Secrets. Steps in `supabase/functions/place-search/README.md` | Address search answers `not_configured`: the Where sheet says search isn't working, and recent places and your own words still work |
| The **Rounds+ test switch**: `update public.app_config set value = 'true' where key = 'plus_test_switch';` Never on live | The SQL editor, on `staging-dev` | A test pass can't be set on a group (`set_test_plus` answers RD096), so nothing behind Rounds+ can be tried without a purchase |
| `.env.staging.json`, copied from `.env.live.json`: staging's `SUPABASE_URL` and publishable key, `WEB_BASE` = `https://dev.rounds-5v4.pages.dev`, the staging widget's `TURNSTILE_SITE_KEY`, and `TEST_PEOPLE_PASSWORD`, the seed's | The Mac, git-ignored | The app talks to live, or can't sign in |

The site key is also in `web/js/config.js`, under `STAGING`. The key and the secret always come from the same widget: change one and the others have to follow.

To give the test people a private password instead, run this in staging's SQL editor and put the same one in `.env.staging.json`:

```sql
update auth.users
   set encrypted_password = extensions.crypt('<the private password>', extensions.gen_salt('bf'))
 where email like '%@example.test';
```

**Why sign-in's secret stays in the dashboard:** Supabase can read it from `supabase/config.toml` for a branch, but its documented way needs the encrypted secret committed to the repo, and secrets don't go in the repo.

## The first release

No tags exist before this system. The first release is **1.5.0** (Caleb, Dec 7): version 1, Sprint 16's groups, Sprint 16.5's circles and Sprint 16.6's Secret Santa question, shipped together. 1.0.0 never went out on its own; `docs/releases/v1.0.0.md` says so.

The first merge into `main` that brings it, the merge of `dev` into `main`, is tagged `v1.5.0` from `pubspec.yaml`'s `1.5.0+1`, with the notes in `docs/releases/v1.5.0.md`. Make that merge the one that carries the build you send to App Review. If 1.5.0 has to change after that, it goes out as 1.5.1.

Sprints 0 to 15 have no sprint tags. They can be added later with "Tag a sprint" and a commit, one at a time, if you want them.
