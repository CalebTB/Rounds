# Sprint 13 · Getting in, finished

Dates: Dec 4. Status: in progress, finished in code and waiting on Caleb's phone steps. Branch `sprint-13/getting-in`.

## What was built

- **Invite links** (`lib/core/links/`): `InviteLinks.build` makes `rounds://join/<CODE>` until `WEB_BASE` is set and `https://roundsapp.net/join/<CODE>` after, and `InviteLinks.codeIn` reads either back. `AppLinksIncomingLinks` hears a link that starts the app or arrives while it runs, and the router opens `/invite/<code>`. `rounds://` is registered on iPhone and Android. The iPhone's associated domain is `roundsapp.net`; Android's https rule is written but commented out (decision 13).
- **The invite link screen** (`lib/features/invite/`; `MvpInvite`, `MvpInviteSheet`, `MvpInviteExpired`, `MvpInviteMember`): the group's letter tile, "Sam invited you to The Usuals", up to three initials and "+n", "n friends are already here", the Up next card, and Join. Join keeps the code as the pending invite and, signed out, opens Make your account (Continue with email, Continue with Apple, the terms line once the domain's terms page is set). Its states: expired or replaced ("Ask Sam for a new link"), unknown (no name), already a member (Open The Usuals), in another group (decision 6), loading, couldn't load and too many tries.
- **Getting in from an invite:** the invite's email and Check your email screens (`MvpInviteEmail`, `MvpInviteCode`) are Sign in's own, pushed over the invite. Your profile from an invite has no step dots (`MvpInviteProfile`) and skips Pay links. Then a joining place (no board; it looks like the setup wait) uses the code and lands on Home, through Allow notifications on a first open. The pending invite is kept on the phone, so the email link opening a closed app still knows it.
- **Join or start remembers an opened invite's code** (decision 16): someone who opened a link but signed up another way finds the code filled in.
- **Invite to group** (`lib/features/crew/invite_*.dart`; `MvpCrewInvite`, `MvpCrewInviteNew`): the QR drawn from the link, the Code and Link rows with Copy (Motion 12), Text it (Messages with the link) and Share (link and code, decision 12). Make a new code is now Make a new link, and swaps the code, link and QR.
- **Copy invite link** in an event's More menus, the host's and a member's (`MvpEventMenu`; decision 7).
- **Sign in with Apple** (`lib/core/auth/supabase_apple_sign_in.dart`, `AppleSignInButton`): iPhone only (decision 2), Apple's own button, white on Welcome and black on Log in and the invite's sheet. It signs in with Apple's id token and a nonce; closing Apple's sheet does nothing, and a failure shows a toast with Retry. Welcome now has three ways in (`MvpWelcome`), and Log in has "or" and Apple under Send link (`MvpLogin`). Continue with email takes Apple's title size beside it (decision 15).
- **The email link:** `sendCode` passes `AppConfig.emailRedirect` (`rounds://auth`, then `https://roundsapp.net/auth`), and `supabase_flutter` signs in from the link by itself on the phone that asked. Check your email moves on when it does. The sign-in screens have the boards' link words back ("We'll send a link and a 6-digit code", "Send link", "Tap the link on this phone, or type the code."). The email is redesigned (decision 14).
- **Motion 1** (`MotionLaunch`): on a first open signed out, the mark gathers on plum and Welcome rises in. **Motion 2** (`MotionReturn`): on a cold start signed in, the mark flies to Home's top bar. Neither plays on resume or a second time, and a link or push opening a deeper place just fades. Reduce Motion fades. The native launch screens are plain plum to match the first frame (`lib/core/launch/`).
- **The web invite page** (`web/join/index.html`; `MvpWebInvite`, `DarkWebInvite`): "Sam invited you to The Usuals" from `invite_preview`, the code with Copy, the two steps, "Get Rounds for iPhone" (Android on hold, decision 13), "I already have Rounds" (`rounds://join/<CODE>`) and Terms · Privacy. It follows the browser's light or dark setting and loads the wordmark's own font. `web/.well-known/apple-app-site-association` names `8BMWV7FR7N.com.calebbyers.rounds` for `/join/*` and `/auth`. `web/_redirects` and `web/_headers` are Cloudflare Pages' rewrite and JSON header.

Tried in the simulator on Dec 4, on the local stack:
- `rounds://join/<code>` signed out showed the invite. Join, Make your account, email, the link in the email (through Safari), Your profile with no dots, then Home with "You're in The Usuals".
- An opened invite left without Join, then a normal sign-up by typed code, Pay links skipped, found the code filled in on "find your crew" and joined.
- Motion 1 on a fresh install, and Welcome's three buttons.

## What was left out, and why

- **Sign in with Google:** the entry's "Not yet". It has no board.
- **Android's link pieces:** on hold (decision 13), with the store button and Apple sign-in on Android (decision 2).
- **Home's half of Motion 2** (the tab bar sliding up, the cards cascading) and **Welcome's buttons rising one by one:** they need Home, the app shell and Welcome's actions, which were other builders' files. The cover fades onto Home, and Welcome's buttons rise as one block.
- **The QR's own motion (Motion 15) and the QR kept light in dark:** not this sprint's motions; dark is Sprint 14.
- **A Paste button for a code copied from the web page:** asked about, not built. Caleb chose remembering an opened link instead (decision 16).

## Schema changes

`20261204215400_finish_getting_in.sql`:
- **`invite_preview(code text)`**, a security definer function anyone may call, signed in or not. It always returns one row: `status` (`live`, `expired` or `unknown`). For live: the group's id, name and photo path, the inviter's first name and photo path, the member count, up to three faces as `{first_name, photo_path}`, and the next scheduled plan's title, start, day, time zone and place name. For expired: the inviter's first name only. It never returns emails, birthdays, addresses or notes.
- **`invite_preview_misses`** (decision 10): one row per unknown code looked up, keyed on a sha256 of the caller's network address. Row-level security is on, with no access for the app. After 10 misses from one address, or 200 from all, within 60 minutes, every lookup is refused with `RD046 too_many_preview_tries`. The limits are in `app_config` (`invite_preview_misses_max_count`, `invite_preview_misses_all_max_count`, `invite_preview_misses_window_minutes`).
- Tests: `invite_preview_test.sql` (27) and `invite_preview_misses_test.sql` (43); `crew_access_test.sql` lists the new definer function.
- Local only, in `supabase/config.toml`: the Apple provider on with client id `com.calebbyers.rounds`, `rounds://auth` and `https://roundsapp.net/auth` among the redirect addresses, and the redesigned templates.

Not on live yet: the migration goes with `supabase db push --remote`, after a `--dry-run`, once the PR is merged.

## Decisions made along the way

Approved by Caleb before the build (Dec 4):

1. **Build now, domain later.** The domain stays one setting (`AppConfig.webBase`, empty until it is bought). The two link files and the web invite page are written into `web/` ready to host. The "Done when" steps that need a real link on a real phone wait for the domain.
2. **Sign in with Apple on iPhone only.** Android keeps email. Apple asks for it on iOS only, and Android would need Apple's web sign-in with a key renewed every six months.
3. **The invite preview as the board draws it,** before sign-in: who invited you, the group, faces, the count and the next plan. It goes only to a live code. Wrong lookups are capped per network address, like the cap on wrong typed codes.
4. **An expired or replaced code shows only who to ask,** the inviter's first name. An unknown code shows the expired screen with no name.
5. **The app's own link scheme, `rounds://`.** `rounds://join/<code>` opens an invite and `rounds://auth` is the email link's way back, until the domain is set. Once the domain is set, shared links and the email link use it.
6. **Someone in another group taps an invite:** a screen laid out like "already a member" names their own group, says Rounds is one group at a time, and has "Open <their group>".

Made while building, each for Caleb to keep or change:

7. **Copy invite link in an event's More menu copies the group's invite link.** An event has no link of its own. Both the host's menu and a member's menu have it.
8. **No photos on the invite before joining.** Profile and group photos sit in members-only buckets, so the preview shows the group, the inviter and the faces as initials, as the board draws them. `invite_preview` still returns the photo paths; the app ignores them.
9. **The security fix to the preview's cap.** The address comes from what Supabase's gateway sets (`cf-connecting-ip`, then the last `x-forwarded-for` entry), never the caller's own first entry. A second cap counts wrong lookups from every address together (200 an hour). The cost: a script can close every preview for an hour, while typed codes keep working.
10. **`invite_preview_misses`** is a new table, though the plan said none. The approved cap needs somewhere to count. Its row for the spec's data model: `` | `invite_preview_misses` | `id`, `address_hash`, `missed_at` | One row per invite-link lookup with an unknown code, keyed on a sha256 of the caller's network address. Nobody reads or writes it but `invite_preview`. After 10 misses from one address, or 200 from all, in an hour, every preview is refused until the oldest ages out. | ``
11. **The domain is `roundsapp.net`** (Caleb, Dec 4). The iOS associated domain, Android's verified https link rule, and the local redirect list carry it now. `WEB_BASE` stays empty until `web/` is hosted there. Otherwise invite links and the email link would point at pages that aren't up yet; `rounds://` links keep working meanwhile.
12. **Share carries the link too** (Caleb, Dec 4). Share now opens with "Join The Usuals on Rounds: <link> or type the code K7Q2XM." and Text it with "Join The Usuals on Rounds: <link>". The invite note reads "Anyone with the QR, the code or the link joins The Usuals.", as `MvpCrewInvite` draws it. Both replace Sprint 1's approved lines.
13. **Android is on hold** (Caleb, Dec 4). The site serves only the Apple side for now. The invite page shows only "Get Rounds for iPhone" (the Android button and its script commented out). `assetlinks.json` moved out of `web/` to `android/app-links/`. The app's https link rule for `roundsapp.net` in the Android manifest is commented out. `rounds://` stays registered on Android, and none of it is served. `web/README.md` says how to bring each piece back.
14. **The sign-in email, redesigned** (Caleb asked, Dec 4). It has the wordmark, "Sign in to Rounds", a plum Sign in button (the link) and "Or type this code" over the code in a soft tile. It is light only, in tables with inline styles so mail apps keep it, and its colours mirror the light tokens. The same design is in `magic_link.html` and `confirmation.html`; the live project's Magic Link and Confirm signup templates take the same, pasted from `<!DOCTYPE html>` down.
15. **Apple's title size, and the email button matches it** (Caleb, Dec 4). Apple's guidelines keep a custom Sign in with Apple button's title at 43% of its height, so at `button-lg` it is about 23 pt. Caleb kept that, and the large button beside it, Continue with email on Welcome and on the invite's sheet, takes the same size and regular weight, as Apple's title is (`ComponentAmounts.appleTitleSize`, `AppButton.matchesAppleTitle`; the weight, Caleb, Dec 4). It applies only where Apple's button shows, so not on Android. Log in's Send link keeps the usual size.
16. **Join or start remembers an opened invite's code** (Caleb asked, Dec 4). When an invite link shows a live invite, the app keeps its code on the phone (`SeenInvite`, read before the app starts like the pending invite). Someone who opened the link but signed up another way finds Join or start's code field already filled in. An expired link forgets the code, and so does getting into a group. Unlike the pending invite, it joins nothing by itself. Someone who only ever had the code (no link) still types it: iOS carries nothing from a web page into a fresh install.

17. **The joining place's outcomes.** A code that turns out expired goes back to the invite, which shows it expired. Too many wrong codes goes to Join or start, which says so. Out of reach shows the error state with Try again, and the invite is still kept. The pending invite is forgotten once the person is in a group, or when they sign out or their session lapses.
18. **Enter a code is hidden for someone already in a group** on the expired screen, since they can't join another. The nameless expired line reads "Ask whoever sent it for a new link." The other-group line is "Rounds is one group at a time, so this invite can't add you to another." The preview isn't asked again by itself after a refusal, only by Try again.
19. **The QR is plum on `surface`, square,** as wide as it can be up to the board's size. The Link row shows "…/join/CODE" and Copy copies the whole link. In a member's More menu, Copy invite link comes first, as in the host's. "Works until {date}." stays, with Make a new link on its own line below.
20. **Log in has Apple too,** under Send link, as `MvpLogin` draws it. Apple's button keeps its own type size at every text size, as Apple's native button does. Every refusal from Supabase during Apple sign-in reads as "other". Settings' sign-out line mentions Apple only on a phone that offers it.
21. **The launch motions' timings are the nearest token sums:** Motion 1 runs about 2.9 s against the board's 3.3 s, and Reduce Motion fades over `durationFast`. The cover holds until the router leaves the setup wait, at most 10 s.
22. **The web page while it can't tell:** while loading, after too many tries, or offline, it reads "You're invited" with the code and no group. An expired or unknown code hides the code card, so it doesn't say to type a dead code.
23. **The publishable key in the web invite page is marked as known to the secret scanner** (Caleb, Dec 5). CI's gitleaks flagged `SUPABASE_PUBLISHABLE_KEY` in `web/join/index.html` as a generic API key. It is public by design, so `.gitleaksignore` lists that one finding's fingerprint, with the reason. The scanner stays on for everything else, and a later change to that line is flagged again.
24. **The sign-in email, second design** (Caleb, Dec 5). It now has a plum header with the real logo (`web/email/rounds-lockup-on-plum.png`, the mark and the Bricolage wordmark drawn as an image, since mail apps load neither SVG nor web fonts; its alt text reads "rounds"), "Sign in to Rounds" in white, the coral button with plum text as Welcome's Continue with email, then the code in a tile under a divider. It sends through Resend from `no-reply@mail.roundsapp.net` (set up Dec 5).
25. **A page for the email's button opened away from the phone** (Caleb, Dec 5). `roundsapp.net/auth` (`web/auth.html`) was a "not found" page. Found when the button, clicked in a computer's browser, confirmed the account and spent the code before it was typed. Now it says "Open this on your phone". After a used or expired link it says "That link has expired"; after a button that worked there, "Your email is confirmed", with a nudge to ask for a new code in Rounds. On an iPhone with Rounds, `/auth` still opens the app. Each email's button and code are one sign-in, so using either spends both.
26. **No "Open mail app" on Check your email** (Caleb, Dec 5). It could only open Apple's Mail, so for anyone on Gmail it opened the wrong app. iPhone fills the 6-digit code in from Mail by itself (the boxes ask for `oneTimeCode`). On the phone, a code typed or filled in is the path that works: Gmail opens the email's button in Chrome, which doesn't hand off to the app. The waiting state now shows Send a new code once its wait is over, and Use a different email. `MvpCode` and `MvpInviteCode` still draw the button. Left unused, for `/prune`: `lib/core/mail/` (the opener, its provider and the platform channel it calls), `test/core/mail/phone_mail_app_opener_test.dart`, `test/support/fake_mail_app_opener.dart` and the harness's `mail` parameter, the strings `codeOpenMailApp` and `codeOpenMailAppFailed`, and the native "open mail app" handlers in the iOS and Android runners.
27. **A sole owner can delete their account, and the group goes with it** (Caleb, Dec 5). This answers Sprint 11's open question: `delete_account` refused every owner (`RD022 owner_must_transfer`), so someone alone in their group could never delete their account, and Apple requires deletion from inside the app. Now an owner whose group has nobody else in it gets the ordinary "Delete your account?" sheet. It says "{group} is deleted with its plans, chat and costs, since nobody else is in it". The app deletes the group's photo from Storage first, as it does the profile photo, then `delete_account` deletes the group and everything in it with the account. An owner with anyone else in the group still transfers first.
28. **The email's button links straight to the app** (Caleb, Dec 5). Before, the button went through Supabase's own page, which spent the link and redirected to `roundsapp.net/auth`. Gmail opens links in a browser, which doesn't hand that redirect to the app, so on Gmail the button never signed in, and iPhone fills codes in only from Apple's Mail and Messages (decision 26). Now both templates link to `https://roundsapp.net/auth?token_hash={{ .TokenHash }}&type=email`, or `rounds://auth?…` when the app asked for that redirect (the local stack). Both addresses are written into the template, so the token never goes to an address a request names. On an iPhone with Rounds that is a universal link, so it opens the app from any mail app. The app reads the hash (`SignInLinks`) and signs in with it (`EmailCodeSignIn.signInWithLink`, Supabase's `verifyOTP` with `token_hash`). That needs no PKCE verifier, so it works on any phone, not only the one that asked. Nothing on the way spends the link. The link and the code are still one sign-in.
    - A link that has run out or was used shows Check your email's expired heading, or on Welcome a problem toast ("That sign-in link has expired or was used") whose Retry opens Log in.
    - A link that couldn't be checked says so in a problem toast whose Retry tries it again.
    - Someone already signed in who opens an old email's link stays as they are.
    - Opened in a phone's browser, `/auth` now shows "Sign in to Rounds" and an Open Rounds button that hands the same link to `rounds://auth`. On a computer it still says "Open this on your phone". The page never uses the hash itself.
    - Go's `html/template` blanks a link whose scheme comes from a value unless it is http or https (`#ZgotmplZ`), another reason both addresses are written out.
    - Emails sent before this change still go through Supabase's page; `/auth` keeps its "That link has expired" and "Your email is confirmed" states for them.

## Set up outside the repo

- **Dec 4, Caleb:** bought `roundsapp.net` at Cloudflare, and hosts `web/` there on Cloudflare Pages from `main`, with no build step and `web` as the output directory. `/terms/` is live; the invite page and link files arrive with this sprint's merge.
- **Dec 4, Caleb:** in Apple Developer, Associated Domains and Sign in with Apple are on for `com.calebbyers.rounds` (Team ID `8BMWV7FR7N`). In the live Supabase project, the redirect URLs now include `rounds://auth` and `https://roundsapp.net/auth`, the Apple provider is on with client ID `com.calebbyers.rounds`, and the Magic Link and Confirm signup templates carry the link beside the code.
- **Dec 4:** `web/join/index.html` reads the live project with its publishable key.
- **Dec 4, Caleb:** the redesigned sign-in email (decision 14) is pasted into the live project's templates.
- **Dec 5, Caleb:** Resend set up for `mail.roundsapp.net`, its DNS records added to Cloudflare by Resend, and the live project's custom SMTP pointed at it, sending as `Rounds <no-reply@mail.roundsapp.net>`. The built-in sender's limit of about 2 emails an hour was why sign-in emails stopped (`over_email_send_rate_limit`).
- **After decision 28 merges, Caleb:** paste the new `magic_link.html` and `confirmation.html` into the live project's Magic Link and Confirm signup templates, from `<!DOCTYPE html>` down. Until then the live email's button still goes through Supabase's page.
- **Still to come:** the App Store link; Android's pieces (decision 13); DMARC for `roundsapp.net`.

## Names added or changed

- **Table `invite_preview_misses` and function `invite_preview`,** both in `docs/names.json`. The table is in the spec's data model (Caleb, Dec 4).
- **Routes:** `/invite/<code>` with `email` and `email/code` under it, and the joining place (`AppRoutes.inviteJoining`).
- **Rename candidates, waiting on Caleb (`/change-name`):**
  - "Make a new link" still lives under the "new code" names: the `inviteNewCode*` string keys, `InviteNewCodeButton`, `InviteNewCodeController`, `NewInviteCode`, `inviteNewCodeProvider`, `askToMakeNewCode`, and the files `invite_new_code*.dart`.
  - `signInSendCode` and `signInSendingCode` now hold "Send link" and "Sending link".
  - The seen invite's store implements `PendingInviteStore`, so that interface could become a general "invite code store".

## Known bugs and rough edges

- **`invite_preview` returns photo paths the app never uses** (`group_photo_path`, `inviter_photo_path`, `faces[].photo_path`). Each path starts with a person's or group's id, so an anon caller holding a live code learns those ids. That's harmless, because row-level security guards everything behind them, but there's no reason to return them. The audit suggests dropping them. That needs either the committed migration changed before it reaches live, or a second migration. Caleb's call.
- **The overall cap on wrong lookups can be used up on purpose.** Someone calling from many network addresses can close every preview for an hour (decision 9). A caller with no address header shares one count with every other such caller.
- **Two local-stack files were already failing before this sprint:**
  - `cold_start_local_stack_test.dart` (2 tests) expects the router's Allow-notifications state to read "settled". Since Sprint 6 it reads "unknown" when signed out and "pending" before the ask. The file was last changed in Sprint 4.
  - `live_answers_local_stack_test.dart` (1 test) times out waiting on a live update. Nothing in this sprint touches RSVPs or live updates.
  - Neither test was changed.
- **Local-stack files trip over each other when run together:** one leaves the test people unable to sign in for the next. Each passes alone on a clean database, apart from the two above. A per-file reset in the runner, or each file cleaning up after itself, would fix it.
- **`supabase start` failed on Dec 5** because the CLI's pinned PostgREST image (`supabase/.temp/rest-version`, v17.1) isn't published. The pin was set back to v16.6, the image the local stack already had, and the stack started. Linking the project again may write v17.1 back.
- **Kong and Supabase Auth on the local stack keep an edited email template's old copy** (Kong served the old length, cut short, and Auth kept the copy that failed to parse). `docker restart supabase_kong_Rounds supabase_auth_Rounds` after editing a template.
- **On a 320-wide phone the QR shrinks with its card.** Whether a camera still reads it there is a phone step.
- **Found on Dec 5, fixed after the merge:** the web page's "Get Rounds for iPhone" still held the `APP_STORE_URL` placeholder. A browser read it as a relative address, so the button opened `/join/APP_STORE_URL`, a "bad code" page. The button now stays hidden until a real `https://` App Store link is filled in (`sprint-13/web-store-link`).
- **The member screen's group mark** shows the group's photo once the crew loads, so it may pop in over the letter tile.

## Done-when checks

From `docs/plan/sprint-plan.md`. Tests run Dec 4 on fakes and the local stack. Only the simulator was used: no real phone, real Apple ID or hosted domain yet. The phone steps are in `docs/sprints/sprint-13-phone-steps.md`.

| Done when | Tests | Simulator | Real phone |
| --- | --- | --- | --- |
| A link tapped in Messages opens Join for that group with the app, and the web page without it | Passed: `sprint13_done_when_test.dart` line 1, `incoming_invite_link_test.dart`, `invite_link_local_stack_test.dart` | Passed for `rounds://join/<code>` (Dec 4); the web page in a browser only | Not run (needs the merge deployed and `WEB_BASE`) |
| An expired or replaced link says so | Passed: line 2, `invite_link_screen_test.dart`, the local stack (replaced and unknown) | Not run | Not run |
| Someone already in the group goes straight in | Passed: line 3, the local stack (no second join) | Not run | Not run |
| The link in the email signs in on the same phone, and the code still works | Passed: line 4, `email_link_test.dart`, `email_code_local_stack_test.dart` (the link to `rounds://auth`, and the code) | Passed: the link through Safari, and a typed code (Dec 4) | Not run |
| Sign in with Apple makes an account, and signing in again returns to the same one | Passed on a fake: line 5, `supabase_apple_sign_in_test.dart` | Not run (needs an Apple ID on the simulator) | Not run |
| The QR scanned with another phone's camera opens the same place as the link | Passed: line 6 (QR, Copy, Share and Text it all carry `InviteLinks.build(code)`, read back to the same code) | Not run | Not run |

## Checks, Dec 4

- **Database:** `supabase test db` after a reset, 69 files, 2,930 tests; `db lint` clean. The access audit passed every check with no must-fix.
- **Local stack:** each file on its own clean database. All pass apart from the two older failures above; `invite_link_local_stack_test.dart` has 4.
- **Flutter:** 4,895 passed, 24 skipped (the local-stack ones); the button, sign-in and invite tests passed again (860) after the last change, the email button's weight.
- **Checks:** analyze, names, references, Dart rules, release guards and push words clean.
- **Design checks:** four of them (invite screens; Invite to group and the menus; sign-in, Apple and profile; motions and the web page), with no must-fix in the app. The fixes they led to are in.

## Where the next sprint picks up

Sprint 14 · Dark mode (no new tables or motions).

1. **Sprint 13 to live and on a phone:**
   - Merge the PR, so Pages deploys the invite page and link files.
   - Push the migration with `--dry-run` first.
   - Set `WEB_BASE=https://roundsapp.net` in `.env.live.json`.
   - Run `docs/sprints/sprint-13-phone-steps.md` on an iPhone.
2. **The dark theme from the same tokens,** following the phone's setting. The launch and Welcome screens, the QR tile and photos keep their light values. The status bar, the Android navigation bar and the keyboard follow the theme.
3. **Each screen walked against its dark board,** set by set, plus the contrast test from the tokens.
