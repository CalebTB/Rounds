# Sprint 18 · The website: make an event from roundsapp.net · the plan

Approved by Caleb on December 10, 2026, for Builds 1 to 8 and Done when 1 to 4. Builds 9 to 13 and Done when 5 to 8, added on December 12, 2026, were approved by Caleb on December 13, 2026.

Builds line 14, Done when 9 and Part D's added work, written on December 13, 2026, were approved by Caleb on December 13, 2026 ("Approve as written" on the coordinator's card).

Written in the "Plan the Rounds website launch" thread on Dec 10, 2026, from the entry in `docs/plan/sprint-plan.md`, Sprint 17's note and PR 66. Caleb made two changes on Dec 10:

- The home page moves to Sprint 17.6 (`sprint-17.6-plan.md`), so this sprint adds the parts with data.
- An event's link preview shows the event's name.

Amended on Dec 12, 2026, from the "One-off invites, end to end" plan of Dec 11 (`one-off-invites-plan.md` in the project library), after Caleb walked Sprint 17 on the simulator. He made three changes:

- A web guest's answer follows them into a new app account.
- They keep it by proving their email, with no account made on the web.
- Android and Google Play are covered.

Amended on Dec 13, 2026, from Part A's build (PR 90). Every event needs a host profile and the database made every profile have a birthday, but the website's form only asks for a name. Caleb chose "Let a profile have no birthday" on Part A's card. Part A made the database change; the app's half is Builds line 14.

## The sprint

**Goal:** someone without the app makes an event on roundsapp.net and shares its link, Partiful-style. It makes the same one-off as Sprint 17 and uses its guest page. A guest who answers on that page and installs the app later finds the event and their answer in their new account.

**Needs first:**

- PR 81 (the one-off Copy invite link fix, and no "Answer as someone else") merged into PR 66.
- Sprint 17 (PR 66) merged into `dev`.
- Sprint 17.6's home page on `main` and brought back into `dev`.

**Screens:**

- `SiteCreate`, `SiteCreatePhone`, `SiteHost`, `SiteHostPhone` and `SiteYourEvents` (`design/INDEX.md`; the Rounds Website preview is the source).
- `SiteInvite` and `SiteInviteAnswered` are not built. Sprint 17's `/e/` page (`V2GuestWebRsvp`, `V2GuestWebEvent`) takes their place.
- "Keep this for the app" (Builds line 9) and "Answered an invite on the web?" (line 10) have no board. See Decided, Dec 12.

**Builds**

1. The preview's Create an event, host's page and Your events move into `web/` on real paths: `/create`, `/events` (Your events) and `/events/<CODE>` (the host's page). No build step and no libraries.
2. Their one data file, `store.js`, changes from the browser's storage to Supabase. That covers making a one-off, reading it, the host's guest list and the bring list.
3. The host signs in at "Create and share the link", with the email code or with Apple. The event belongs to their account, so it is in the selector when they open the app.
4. The invite link is `roundsapp.net/e/<CODE>`. It opens the app when the app is installed, and Sprint 17's guest page when it isn't.
5. The home page's Create an event buttons, the One-offs band and its nav link come back (17.6 held them out). Confetti shows once, when the link is made.
6. Turnstile on making an event, and limits on how many events one account and one network address can make.
7. An event has a start time only, and its code is 8 characters, as in the app.
8. `/e/` gets the site's footer and a link preview for Messages, WhatsApp, Slack and the like.
   - The preview's title is the event's name, with the Rounds card image and "You're invited on Rounds".
   - A Cloudflare Pages Function on `/e/*` reads the name through the `guest` function and writes it into the page's `og:title` and `<title>`.
   - A cancelled, ended or unknown link gets the plain Rounds preview.
   - Nothing else about the event (date, place, host, guests) goes in the preview.
9. On `/e/`, after answering, the guest page offers "Keep this for the app".
   - The guest types an email, gets a 6-digit code, and types it in.
   - Once the code checks out, their guest row holds that proven email. No account is made.
   - The page then says to sign in to the app with that email, beside Get Rounds for iPhone.
   - The email can be changed by proving another one. It is never shown to the host or to other guests.
10. The app claims web answers in two ways.
    - **Automatically, after every sign-in.** Every guest row whose proven email is the account's email becomes the account's, the way `claim_guest` makes one row the caller's.
    - **"Answered an invite on the web?"** A row on the profile, for someone signed in with another address, such as Apple with Hide My Email. It sends a code to the email used on the page. Once the code checks out, that email's rows become the account's.
    - Either way the one-offs land in the selector with their answers, and a toast says how many came over.
11. `.env.android.json` gets `WEB_BASE`, so Android shares `roundsapp.net/e/<CODE>` links, as iOS does.
12. Google Play sits beside Get Rounds for iPhone on `/e/`, behind a `PLAY_STORE_URL` constant. It stays hidden until Play production is open.
13. The guest token moves out of the `guest` function's URLs. The page sends `?code=…&token=…` today, which the automated security review flagged on Dec 11. The token goes in the POST body, or in a header that `handler.ts` and its CORS rules accept.

14. A profile can have no birthday. Someone who signs up as a host on the website gives a name only.
    - The app reads a profile with no birthday without failing (today `supabase_you_repository.dart` and `supabase_crew_repository.dart` expect one).
    - That person is left out of birthday lists, tiles, reminders and the calendar feed until they have one.
    - The first time they sign in to the app, setup sends them to the birthday step already built, before they land. Nobody who signed up in the app is asked again.

**Tables:**

- **Changed: `profiles`.** The birthday's month and day may both be empty, together (Part A's second migration, `20261213074800_profiles_birthday_optional.sql`). The spec's `profiles` row needs the same change, as Caleb's edit.
- **New: `email_codes`.** A 6-digit code sent to an email, stored only as a hash, with an expiry, a count of tries and what it's for: a guest row (line 9) or a signed-in account (line 10).
- **Changed: `event_guests` gains `proven_email`.** It is null until a code checks out, and readable only by the server functions.
- **Changed: `rate_counts`** gains the kinds `web_events_account`, `web_events_address`, `email_codes_email` and `email_codes_address`.
- **Changed: `app_config`** gains their limits.
- **New server functions:** `claim_web_answers()` (line 10, automatic) and `claim_web_answers_with_code(email, code)` (line 10, "Answered an invite on the web?").
- All of these go into `docs/names.json` in the change that makes them.

**Motions:** none new. The preview's create and host page motion, with confetti only when the link is made.

**Not yet:** everything else stays in the app: group events, chat, and Secret Santa, which needs accounts for the draw. A guest's share of the cost comes with Sprint 21. The Google Play button stays hidden until Play production opens, which needs 12 testers opted in for 14 days.

**Done when**

1. Someone with no app makes an event on a laptop, signs in, and gets a link to share.
2. A friend opens that link on a phone and answers on Sprint 17's page.
3. The host sees the answer on the web page, and in the app after signing in there with the same account.
4. A script making events is refused once it passes the limit.
5. A friend with no app answers on the page, proves their email there, installs the app, signs in with that email, and lands with the one-off in the selector and their answer saved. No account exists for them until they sign in to the app.
6. The same friend signs in to the app with Apple and Hide My Email instead. They use "Answered an invite on the web?" with the email from the page, and get the one-off and their answer.
7. An Android build's shared link is `roundsapp.net/e/<CODE>`.
8. The guest token appears in no URL the page requests.
9. Someone who made their account on the website signs in to the app for the first time, is asked for their birthday on the step already built, and lands with their one-off in the selector. Before they give it, friends' birthday lists and Crew open as usual and simply don't show them.

## Decided

- Dec 6 (Caleb): a host on the web needs an account, so the event has an owner to open it in the app later.
- Dec 6 (Caleb): the website uses the app's type. Bricolage Grotesque stays for the wordmark only.
- Dec 6 (Caleb): an event has a start time only, on the web as in the app.
- Dec 6 (Caleb): the event's code is 8 characters, the same as the invite code.
- Dec 6 (assumed in the entry): the hero plays once a visit, and confetti shows once, when the link is made.
- Dec 9 (Caleb, Sprint 17): the guest pages go live with v2, since Pages serves `main`. The same holds here. The create flow needs Sprint 17's and 18's server pieces on the live database, and they arrive with the v2 release. Until then it runs against staging only.
- Dec 10 (default): paths `/create`, `/events`, `/events/<CODE>`.
- Dec 10 (default): no Supabase library. Sign-in and data go through Supabase's REST endpoints with `fetch`, and the session is kept in the browser's storage, like the guest token.
- Dec 10 (Caleb): an `/e/` link's preview includes the event's name, and only the name: no date, place or people (Builds line 8). The privacy policy says so (17.6 Part A writes that line).
- Dec 10 (default): limits of 5 events a day per account and 10 a day per network address, in `app_config`.
- Dec 11 (Caleb): "Answer as someone else" is gone from `/e/` (PR 81). It forgot the browser's token and left the first answer with no way to change or remove it.
- Dec 11 (Caleb): a web guest keeps their answer by proving an email. No account is made on the web, because "i dont want people to create second accounts and not know why". Matching on the account's email alone isn't enough, since Apple's Hide My Email gives the app a relay address. That is why line 10 has the in-app proof too.
- Dec 11 (Caleb): these go into Sprint 18, not a sprint of their own. Part B builds the same kind of email code.
- Dec 12 (default): the guest codes are sent by the `guest` function through Resend from mail.roundsapp.net, the same sender as sign-in, with a Resend API key in the function's secrets (Caleb sets it on staging, and on live with v2). On the local stack they go to Mailpit. The code email names the event and nothing else about it.
- Dec 12 (default): codes are 6 digits, last 10 minutes and allow 5 tries. Sends are limited to 3 an hour per email and 10 an hour per network address, in `app_config`.
- Dec 12 (default): a proven email is kept on the guest row until the row is claimed or the event is deleted, then cleared. The privacy policy gains one line for it (Part C writes it).
- Dec 12 (default, Caleb to confirm or draw boards): the two new pieces have no board.
  - "Keep this for the app" uses the guest page's own field, button and chip styles, under the answer.
  - "Answered an invite on the web?" uses the app's sign-in email and code screens (`MvpEmail`, `MvpCode`) with their own words.
- Dec 13 (Caleb, card on Part A): a profile may have no birthday, so a host can sign up on the website with a name only. Not chosen: asking for the birthday on the web, or letting only app users host.
- Dec 13 (default): the app still asks everyone for a birthday. A web-made profile is sent to the existing birthday step at its first app sign-in, with no skip, so no new screen or board is needed. Say so if you'd rather it be skippable or asked later.
- Dec 13 (default): this goes into Part D, not a part of its own, because both change what happens right after sign-in (`setup_redirect.dart`).

## Parts

| Part | What it builds | Branch | Starts after | Done when lines |
| --- | --- | --- | --- | --- |
| A | Schema and server: limits, making a one-off from the web, email codes and the claims | `sprint-18/server` | PR 66 merged into `dev` | 4, 8 (server half) |
| B | The site: create, host's page, Your events, sign-in, the `/e/` preview | `sprint-18/site` | A merged into `dev` | 1, 2 |
| C | The guest page: footer, Keep this for the app, Google Play, the token out of URLs | `sprint-18/guest-page` | A merged into `dev` | 8 |
| D | The app: claiming web answers, Android's link, profiles with no birthday | `sprint-18/app-claim` | A merged into `dev` | 6, 7, 9 |
| Close | Checks together, phone steps, note and hand-off | `sprint-18/close` | A, B, C and D merged | 3, 5, all on staging |

B, C and D run at the same time once A is merged.

### Part A · Schema and server

- **Builds:**
  - Lines 6 and 7.
  - The server half of 9, 10 and 13: `email_codes`, `event_guests.proven_email`, the rate kinds and limits, `claim_web_answers()`, `claim_web_answers_with_code(email, code)`.
  - New `guest` function actions: send a code, and check a code against a guest row.
  - The `guest` function takes the token in the body or a header, not the URL.
- **Owns:** `supabase/migrations/` (one migration), `supabase/tests/`, `supabase/functions/guest/` and a `host` Edge Function (or a new action on an existing one: the thread's call, recorded in its note). Also `docs/names.json`.
- **Gives the other parts:**
  - Part B: one request that takes the signed-in host's token, a Turnstile token and the form. It checks the limits, calls `create_event` with a null group and guests on, and returns the code. Plus the reads the host's page needs (the event, `event_people`, the bring list), all through existing access rules.
  - Part C: the `guest` actions to send a code to an email for the browser's guest row and to check it, with the token in the body.
  - Part D: `claim_web_answers()`, a send-code action for a signed-in caller, and `claim_web_answers_with_code(email, code)`. Each claim returns the event ids it claimed.
- **Done when:** 4, and the server half of 8.
- **Notes:**
  - Reuse Sprint 17's address counting (`guest_address_limit`).
  - A claim moves a guest row exactly as `claim_guest` does (answer, plus-ones, bring-list claims, and a delete when the caller already reaches the event), so share that code rather than copying it.
  - A wrong code, an expired code and a used code all give the same error.
  - Database tests: a fresh account claims by its email, a different account claims with a code, a wrong email learns nothing, and the host never reads `proven_email`.
  - Run `/rls-audit`.

### Part B · The site

- **Builds:** lines 1 to 5, and line 8's preview.
- **Screens and boards:** `SiteCreate`, `SiteCreatePhone`, `SiteHost`, `SiteHostPhone`, `SiteYourEvents`.
- **Owns:** `web/create/`, `web/events/`, the preview's `create.js`, `host.js`, `store.js` and `confetti.js`, and `web/_redirects` for `/events/*`. Also the home page's held-back pieces, and the Pages Function for `/e/*` previews (`web/functions/e/`, or wherever the Pages project's functions folder is; check its settings).
- **Leaves alone:** `web/e/` (Part C) and the legal pages.
- **Done when:** 1 and 2, and an `/e/` link pasted into Messages shows the event's name.
- **Notes:**
  - The preview lookup comes from Cloudflare's servers, not the visitor, so it must not spend Sprint 17's per-address miss limit on Cloudflare's address. Either pass the visitor's address on, or give the preview a read that returns only the name and has its own limit (Part A adds it if needed).
  - Sign in with Apple on the web needs a Services ID and a return URL in Caleb's Apple Developer account and in Supabase Auth. Write those steps for him, and build email sign-in first so the sprint isn't blocked on them.
  - Supabase Auth needs `https://roundsapp.net/events` in its redirect URLs.

### Part C · The guest page

- **Builds:**
  - Line 8's footer.
  - Line 9's page half: "Keep this for the app", its email and code steps, and the words that follow.
  - Line 12, and line 13's page half.
- **Owns:** `web/e/`, `web/README.md`, and the privacy policy's line for a guest's proven email.
- **Leaves alone:** everything Part B owns.
- **Done when:** 8.
- **Notes:**
  - A guest who doesn't keep it loses nothing: Open in Rounds and the answer work as today.
  - Update `docs/sprints/sprint-17-phone-steps.md` only if a step there changes.

### Part D · The app

- **Builds:** line 10, line 11 and line 14.
- **Owns:**
  - `lib/features/one_offs/claim/`, the profile's new row, and the strings for both.
  - The repository methods for the two claims, behind the one-offs repository's interface.
  - `.env.android.json`.
  - For line 14: the profile model and the You and Crew repositories where they read a birthday, the birthday lists and tiles where they assume one, and the setup redirect's check that sends a profile with no birthday to the birthday step.
- **Leaves alone:** sign-in itself (`lib/core/auth/`). It runs the claim after sign-in, where a pending invite and a pending guest claim are picked up today (`lib/core/navigation/setup_redirect.dart` and `route_gate.dart`).
- **Done when:** 6, 7 and 9.
- **Notes:**
  - Line 14 changes no screen's look. If it turns out to need new words or a new screen, stop and say so.
  - The automatic claim must not slow sign-in or block it: it runs after the person lands, and a failure is silent and retried at the next sign-in.
  - Test it with the fake repository, with no Supabase.

### Close

`/sprint 18 close`:

- the full checks on `dev`, `/rls-audit`, and a `reviewer` pass against this plan;
- the phone steps on staging, including line 5 with a fresh install and line 6 with Hide My Email;
- `/handoff`.

The site's create flow and the guest page's new pieces reach the public only with the v2 release.
