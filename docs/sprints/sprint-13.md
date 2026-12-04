# Sprint 13 · Getting in, finished

Dates: Dec 4 to . Status: in progress. Branch `sprint-13/getting-in`.

## What was built

_Filled in by `/handoff`._

## What was left out, and why

- **Sign in with Google:** the entry's "Not yet". It has no board.

## Schema changes

_Filled in by `/handoff`._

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
15. **Apple's title size, and the email button matches it** (Caleb, Dec 4). Apple's guidelines keep a custom Sign in with Apple button's title at 43% of its height, so at `button-lg` it is about 23 pt. Caleb kept that, and the large button beside it, Continue with email on Welcome and on the invite's sheet, takes the same size (`ComponentAmounts.appleTitleSize`, `AppButton.matchesAppleTitle`). It applies only where Apple's button shows, so not on Android. Log in's Send link keeps the usual size.
16. **Join or start remembers an opened invite's code** (Caleb asked, Dec 4). When an invite link shows a live invite, the app keeps its code on the phone (`SeenInvite`, read before the app starts like the pending invite). Someone who opened the link but signed up another way finds Join or start's code field already filled in. An expired link forgets the code, and so does getting into a group. Unlike the pending invite, it joins nothing by itself. Someone who only ever had the code (no link) still types it: iOS carries nothing from a web page into a fresh install.

## Set up outside the repo

- **Dec 4, Caleb:** bought `roundsapp.net` at Cloudflare, and hosts `web/` there on Cloudflare Pages from `main`, with no build step and `web` as the output directory. `/terms/` is live; the invite page and link files arrive with this sprint's merge.
- **Dec 4, Caleb:** in Apple Developer, Associated Domains and Sign in with Apple are on for `com.calebbyers.rounds` (Team ID `8BMWV7FR7N`). In the live Supabase project, the redirect URLs now include `rounds://auth` and `https://roundsapp.net/auth`, the Apple provider is on with client ID `com.calebbyers.rounds`, and the Magic Link and Confirm signup templates carry the link beside the code.
- **Dec 4:** `web/join/index.html` reads the live project with its publishable key.
- **Dec 4, Caleb:** the redesigned sign-in email (decision 14) is pasted into the live project's templates.
- **Still to come:** the App Store link; Android's pieces (decision 13); `WEB_BASE` once the merge is deployed; Resend.

## Names added or changed

## Known bugs and rough edges

- **`invite_preview` returns photo paths the app never uses** (`group_photo_path`, `inviter_photo_path`, `faces[].photo_path`). Each path starts with a person's or group's id, so an anon caller holding a live code learns those ids. That's harmless, because row-level security guards everything behind them, but there's no reason to return them. The audit suggests dropping them. That needs either the committed migration changed before it reaches live, or a second migration. Caleb's call.
- **The overall cap on wrong lookups can be used up on purpose.** Someone calling from many network addresses can close every preview for an hour (decision 9). A caller with no address header shares one count with every other such caller.

## Done-when checks

## Where the next sprint picks up
