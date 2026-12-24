# web

The pages on roundsapp.net, served by Cloudflare Pages from `main`. A change here is live about a minute after it merges, with no app release (`docs/RELEASES.md`). None of these pages is legal advice. Every legal page speaks for Caleb, so he reads its words before they merge, and its "Last changed" date moves when they do. Every page says `help@roundsapp.net`, the same address as `AppConfig.helpEmail`.

| Page | Served at | What it is | Who points at it |
| --- | --- | --- | --- |
| `index.html` | `/` | The home page (Sprint 17.6): the Rounds Website preview's home view, with its motion. Apple's and Google's store badges once each link is public (until then "The app is on its way to iPhone and Android") | App Store Connect: Marketing URL. Play Console: Website |
| `privacy/index.html` | `/privacy` | The privacy policy (Sprint 17.6) | App Store Connect: Privacy Policy URL. Play Console: Privacy policy. In the app: Settings' "Privacy policy" row (Sprint 17.6 Part C) |
| `terms/index.html` | `/terms` | The terms of use, with the privacy policy and child safety standards linked at the top. Until the app's Privacy policy row ships, today's Settings row "Terms and privacy" opens this page | Play Console: trader status. In the app: Settings' "Terms" row |
| `help/index.html` | `/help` | Help and contact: the address, a reply time, common questions, links to every page | App Store Connect: Support URL. Play Console: Website or support (with the email) |
| `delete-account/index.html` | `/delete-account` | How to delete an account with or without the app, what goes and what stays, and how a web guest has their answer removed | Play Console: Data deletion, Delete account URL |
| `child-safety/index.html` | `/child-safety` | Child safety standards (Dec 10) | Play Console: Child safety standards |
| `404.html` | any address with no page | "There's no page here", with a 404. While it exists, Pages doesn't fall back to the home page for unknown addresses | |
| `robots.txt` | `/robots.txt` | Keeps crawlers out of invite links, sign-in and calendar feeds | |
| `favicon.ico`, `apple-touch-icon.png` | `/favicon.ico`, `/apple-touch-icon.png` | The app icon, for browser tabs and a phone's home screen. Browsers ask for both at these addresses without a tag | |
| `og-image.png` | `/og-image.png` | The home page's link preview, 1200 by 630, from the Play feature graphic, named in the home page's `og:image` tag | |

## The site's look (Sprint 17.6)

Every page shares one header (the wordmark, back to `/`) and one footer: Help, Privacy, Terms, Child safety, Delete your account, © Caleb Byers. `/join`, `/auth` and `/e` keep their own look and take the footer (`/e` from Sprint 18). The home page is built from the Rounds Website preview (boards `SiteHome` and `SiteHomePhone`; the preview is the source). Create an event, the One-offs band and its nav link came back with Sprint 18 (below).

| File | What it is |
| --- | --- |
| `css/tokens.css` | The design system's tokens, light and dark, copied unchanged from the preview |
| `css/base.css` | What every page shares: type, the header, buttons, store badges, cards. Headlines use the app's type; Bricolage Grotesque (`fonts/`) is the wordmark's alone, self-hosted, so no Google Fonts and no cookies |
| `css/footer.css` | The one footer, on every page, `/join` and `/auth` included |
| `css/doc.css` | The pages that are mostly words: privacy, terms, help, delete your account, child safety, the 404 |
| `css/home.css`, `css/motion.css` | The home page and its motion. The hero plays once a visit. With Reduce Motion, nothing moves |
| `js/site.js` | On every page: the store links, named once (`APP_STORE_URL`, `PLAY_STORE_URL`, `PLAY_PUBLIC`), and the top bar's line on scroll. `/join` and `/e` read their store links from here |
| `js/dom.js`, `js/motion.js`, `js/home.js` | The home page's scenes, scroll motion and live demos |

### Store buttons

Apple's "Download on the App Store" and Google's "Get it on Google Play" badges, official and unaltered, each shown only once its link is public:

- **App Store:** once Rounds is on the App Store, add Apple's badge (black, US English, SVG, from Apple's marketing tools) as `badges/app-store.svg`, and put `https://apps.apple.com/app/id<the Apple ID>` in `APP_STORE_URL` in `js/site.js`. The invite page's and the guest page's iPhone buttons turn on with it.
- **Google Play:** once Rounds reaches production, add Google's badge (English, PNG, from Google's badge page) as `badges/google-play.png`, and set `PLAY_PUBLIC` to `true` in `js/site.js`. Google's trademark line shows in the footer with it, and the guest page's "Get Rounds for Android" turns on (Sprint 18).

A badge whose file isn't there stays hidden, link or not.

The words a store needs from each page:

- **Privacy policy:** titled "Privacy policy", names the developer (Caleb Byers) and the contact, and matches the Play Data safety form and Apple's privacy answers (`docs/app-store/`). When the app starts keeping something new, the policy and both forms change together.
- **Delete account:** names the app as both stores list it ("Rounds", "Rounds: Plans with Friends"), with the steps first and no "open the app" as the only way.

`_headers` marks `/join/*`, `/e/*`, `/auth` and `/ics/*` `X-Robots-Tag: noindex`. To check, once the site deploys: `curl -I https://roundsapp.net/join/ABCDEFGH` shows `x-robots-tag: noindex`.

The calendar feed is `<domain>/ics/<token>.ics` once `WEB_BASE` is set. `web/_redirects` sends `/ics/*` to the `ics` function at the Supabase project's address with a 302, since Pages can't proxy to another domain (Sprint 14.5). If the project ever moves, change that line.

## Sprint 13: invite links

| File | Served at | What it is |
| --- | --- | --- |
| `join/index.html` | `<domain>/join/<CODE>` | The web invite page, for a phone without the app. One page for every code: the host rewrites `/join/*` to it |
| `.well-known/apple-app-site-association` | `<domain>/.well-known/apple-app-site-association` | Lets the iPhone app open `/join/*`, `/e/*` and `/auth` links |
| `.well-known/assetlinks.json` | `<domain>/.well-known/assetlinks.json` | Lets the Android app open `/join/*` and `/auth` links (Dec 10) |

To try the invite page without a host, open `web/join/index.html?code=ABCDEF` in a browser. With no code in the path it reads `?code=`. Until `SUPABASE_URL` is filled in it shows the generic page with the code and doesn't call Supabase.

### Fill in before hosting

- `join/index.html`, the constants at the top of the script: `SUPABASE_URL` (`https://<ref>.supabase.co`) and `SUPABASE_PUBLISHABLE_KEY` (the project's publishable key, `sb_publishable_…`; it is meant to be public, but never put the secret or service key here). The store links are in `js/site.js`.
- `.well-known/apple-app-site-association`: filled in with the Team ID `8BMWV7FR7N` (Dec 4).

## Sprint 17: the guest page

| File | Served at | What it is |
| --- | --- | --- |
| `e/index.html` | `<domain>/e/<CODE>` | An event's link, for someone without an account. One page for every code: the host rewrites `/e/*` to it (`_redirects`), so its styles and script are in the file |

Built from the boards `V2GuestWebRsvp`, `V2GuestWebEvent` and their Wide twins. Before answering, a guest sees the event, how many are going and the form: a name, Going, Maybe or Can't go, and Bringing anyone while going. After answering, who's coming, the bring list (Claim, and Undo on their own thing), their answer with Change, "The chat is in the app" with Get Rounds for iPhone and, on a phone, Open in Rounds (`rounds://e/<CODE>?g=<token>`). There is no "Answer as someone else": it left the old answer with no way to change or remove it (Caleb, Dec 11). It shows no cost share yet (Sprint 21) and nothing else from the group. Dates and times are in the event's time zone, with the zone's short name when the browser is in another one.

- **The server** is the `guest` Edge Function (`supabase/functions/guest/README.md`). The page never talks to the database itself.
- **The guest token** the function hands back on the first answer is kept in localStorage under `rounds.guest.<CODE>`. The page forgets it when the token no longer names a guest (the host removed them). From Sprint 18 it goes in no URL the page requests: the page's GET sends it in the `X-Guest-Token` header, and every POST in its body. The one place it still rides in an address is Open in Rounds (`rounds://e/<CODE>?g=<token>`), which hands it to the app on the same phone and never reaches a server.
- **Turnstile** checks each answer, with the widget in interaction-only mode: it shows only when Cloudflare wants a tick.
- **Keep this for the app** (Sprint 18, no board: the page's own field, button and chip). Under the answer, a guest can type an email, get a 6-digit code (`send_code`, with a Turnstile token of its own: the widget moves here once the form is gone) and type it (`check_code`). Once it checks out, the guest row keeps that email as `proven_email`, no account is made, and the page says to sign in to Rounds with that email beside the store buttons. The app then claims the answer at sign-in (Sprint 18, Part D). Another email can be proven in place of it. Only this guest's own page sees the email; the host and other guests never do. A guest who skips it loses nothing: Open in Rounds and the answer work as before.
- **Get Rounds for Android** shows beside Get Rounds for iPhone once `PLAY_PUBLIC` is true in `js/site.js`, first on an Android phone. Until then it stays hidden, testers included.
- **The footer** is the site's own (`css/footer.css`), as on every page.
- **States:** loading (the page's shape, after 300ms), the form, answered, a cancelled event, an event that's over (no form, and no Change: "This one's over"), a link that has ended or doesn't work, couldn't load (with Try again, also after 10 seconds), and too many tries. A bring-list claim the server answers with guest_not_found (the host removed the answer, or the link changed) forgets the token and reloads.

To try it without a host, serve `web/` (`cd web && python3 -m http.server 8000`) and open `http://localhost:8000/e/?code=<CODE>`. Over plain http the page calls the local stack's functions at port 54321 of the same host and uses Cloudflare's always-pass test site key, `1x00000000000000000000AA`, which pairs with the test secret in `supabase/functions/.env.example`. Serve the `guest` function as its README says.

### Fill in before hosting

- `js/config.js`: the Turnstile widget's site key (public), in `turnstileSiteKey` for the live and staging projects. The guest page reads its project and site key there too, since the Sprint 18 close, so they are named once with the create flow's: roundsapp.net asks the live project, Pages' preview of `dev` asks staging, and plain http the local stack. Live and staging each have a widget of their own: live's list of hostnames needs `roundsapp.net`, staging's `rounds-5v4.pages.dev`, which covers the `dev` preview. The store links come from `js/site.js` (until `APP_STORE_URL` is set there, Get Rounds for iPhone is hidden).
- The function's secrets, `TURNSTILE_SECRET_KEY` and `WEB_BASE`, and from Sprint 18 `RESEND_API_KEY`: without it every "Keep this for the app" code is refused, and the page says codes can't be sent right now.

## Sprint 18: make an event on the website

Someone without the app makes a one-off on the website, signs in and shares its `/e/` link (Sprint 18 Part B; plan `docs/sprints/sprint-18-plan.md`, note `docs/sprints/sprint-18.md`). Built from the Rounds Website preview (boards `SiteCreate`, `SiteCreatePhone`, `SiteHost`, `SiteHostPhone`, `SiteYourEvents`; the preview is the source). It goes live with the v2 release: until then roundsapp.net serves `main`, and the pages work on Pages' preview of `dev` against staging.

| File | Served at | What it is |
| --- | --- | --- |
| `create/index.html` | `/create/` | Create an event: the form, the live invite beside it, then sign-in at "Create and share the link". `/create/?edit=<CODE>` is the same form for Edit event |
| `events/index.html` | `/events/` and `/events/<CODE>` | Your events, and one event's host page (the link, Going, Maybe, Can't go, the bring list, Edit and Remove). `_redirects` rewrites `/events/*` to it; `_headers` marks both `noindex` |
| `../functions/e/[code].js` | `/e/<CODE>` | A Pages Function at the repository's root (`functions/README.md`): the invite's link preview, the event's name only |

| Script | What it does |
| --- | --- |
| `js/config.js` | Which Supabase project and Turnstile site key, by address: roundsapp.net the live project, any other https address (the `dev` preview) staging, plain http the local stack. The guest page reads it too. Every key here is publishable |
| `js/api.js`, `js/store.js` | Supabase's REST endpoints with `fetch`, no library. `store.js` is the one data file: the `host` function to make an event, then the event, `event_people`, the bring list, `my_one_offs`, `update_event`, `cancel_event`, `add_slot` and `remove_slot` with the host's own token |
| `js/auth.js`, `js/signin.js` | Sign-in with the app's email and its 6-digit code; the session is kept in the browser's storage. Sign in with Apple is built and hidden (`APPLE_SIGN_IN`) until its Services ID is set up (`docs/sprints/sprint-18-part-b.md`). A session in the address counts only when this tab started Sign in with Apple |
| `js/turnstile.js` | One Turnstile widget per page, spent by making an event and by sending a sign-in code |
| `js/create.js`, `js/host.js`, `js/events.js`, `js/nav.js`, `js/confetti.js`, `js/format.js`, `js/ui.js` | The form, the host's page, Your events, the top bar, confetti once when the link is made, dates and small parts |
| `css/forms.css`, `css/event.css` | The create flow's fields, switch, toast and the invite card |

To try it locally: `node tool/serve_web.cjs` serves `web/` as Pages does, with the local stack and `supabase functions serve` running; `tool/create_flow_check.cjs` walks it end to end. Sign-in codes land in Mailpit.

### Fill in before hosting (Sprint 18)

- `js/config.js`: the Turnstile site key in `turnstileSiteKey`, for live (the app's own sign-in widget, Dec 18) and for staging ("Rounds staging", Dec 23).
- The `host` and `guest` functions' secrets on each project: `TURNSTILE_SECRET_KEY` (that project's widget's), `WEB_BASE` (roundsapp.net, and on staging also the `dev` preview's address after a comma), and `RESEND_API_KEY` for the code emails. A merge into `dev` deploys the functions themselves to staging (`supabase/config.toml`, `verify_jwt = false`).
- Supabase Auth, URL Configuration: `https://roundsapp.net/create/` and `https://roundsapp.net/events/` in the redirect URLs (staging: the `dev` preview's).

### Android

Android was on hold from Dec 4 to Dec 10, when Rounds 1.5.1 went to Google Play's closed test track (Alpha) with Play App Signing. App Links came back after it:

- `.well-known/assetlinks.json` (moved here from `android/app-links/`) holds the SHA-256 of the Play app-signing key, from Play Console, Test and release, App signing. Google re-signs every build installed from Play with that key. The upload key isn't listed, so a build installed outside Play opens links in the browser, not the app; add its SHA-256 to `sha256_cert_fingerprints` if that should change. `_headers` serves the file as `application/json`.
- `join/index.html` shows "Get Rounds for Android" with `PLAY_STORE_URL` (`js/site.js`), first and primary on an Android phone. While `APP_STORE_URL` is still a placeholder and the iPhone button hidden, other phones and computers don't see it either. Until the app is in production, that store page opens only for testers who have opted in to the closed test.
- `android/app/src/main/AndroidManifest.xml` has the https `intent-filter` for `roundsapp.net` (`/join` prefix, `/auth`) with `autoVerify`. It isn't in 1.5.1: it ships with the next Android build.

To check, once the site deploys: `curl -I https://roundsapp.net/.well-known/assetlinks.json` shows `200` and `application/json`, with no redirect. Once that build is installed from Play: `adb shell pm get-app-links com.calebbyers.rounds` shows `roundsapp.net: verified`.

### Hosting

- `/.well-known/apple-app-site-association` and `/.well-known/assetlinks.json` are served as `application/json`, over https, with no redirect (not from `www.` to the bare domain or back).
- `/join/*` is rewritten (not redirected) to `join/index.html`, so the address bar keeps the code. On Netlify: `/join/*  /join/index.html  200` in `_redirects`. On Vercel: a rewrite from `/join/:code` to `/join/index.html`. On Cloudflare Pages, `web/_redirects` and `web/_headers` already do both (the target there is `/join/`, as Pages redirects `index.html` to its folder).

### In the app, once the domain exists

iOS, `ios/Runner/Runner.entitlements`, inside the `<dict>`:

```xml
	<key>com.apple.developer.associated-domains</key>
	<array>
		<string>applinks:<domain></string>
	</array>
```

Turn on Associated Domains for the app ID in the Apple Developer account too.

Then:

- `.env.json`: set `"WEB_BASE": "https://<domain>"`.
- Supabase project, Authentication, URL Configuration: add `https://<domain>/auth` to the redirect URLs.
