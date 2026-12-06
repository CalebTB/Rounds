# web

The pages that live on Rounds' domain, drafted in Sprint 11 (decision 1) for
when the domain is bought. Nothing here is hosted yet.

| Page | Served at | What it is |
| --- | --- | --- |
| `index.html` | `<domain>/` | The home page (Sprint 15): what Rounds is, the App Store button once `APP_STORE_URL` is filled in (until then "Coming soon"), and links to the terms, help and account deletion |
| `terms/index.html` | `<domain>/terms` | Terms and privacy, one page. Settings' "Terms and privacy" row opens it once `WEB_BASE` is set |
| `delete-account/index.html` | `<domain>/delete-account` | How to have your account deleted without the app |

Before hosting, Caleb:

- reads both pages and changes what he wants (they are drafts, not legal advice);
- checks the Help and contact address. Both pages say `help@roundsapp.net` since Sprint 15, the same address as `AppConfig.helpEmail`;
- sets the date at the top of the terms.

The calendar feed is `<domain>/ics/<token>.ics` once `WEB_BASE` is set. `web/_redirects` sends `/ics/*` to the `ics` function at the Supabase project's address with a 302, since Pages can't proxy to another domain (Sprint 14.5). If the project ever moves, change that line.

## Sprint 13: invite links

| File | Served at | What it is |
| --- | --- | --- |
| `join/index.html` | `<domain>/join/<CODE>` | The web invite page, for a phone without the app. One page for every code: the host rewrites `/join/*` to it |
| `.well-known/apple-app-site-association` | `<domain>/.well-known/apple-app-site-association` | Lets the iPhone app open `/join/*` and `/auth` links |

To try the invite page without a host, open `web/join/index.html?code=ABCDEF` in a browser. With no code in the path it reads `?code=`. Until `SUPABASE_URL` is filled in it shows the generic page with the code and doesn't call Supabase.

### Fill in before hosting

- `join/index.html`, the constants at the top of the script: `SUPABASE_URL` (`https://<ref>.supabase.co`), `SUPABASE_PUBLISHABLE_KEY` (the project's publishable key, `sb_publishable_…`; it is meant to be public, but never put the secret or service key here), and `APP_STORE_URL`.
- `.well-known/apple-app-site-association`: filled in with the Team ID `8BMWV7FR7N` (Dec 4).

### Android, on hold

Android is on hold (Caleb, Dec 4), so the site serves only the Apple side. To bring it back:

- Move `android/app-links/assetlinks.json` to `web/.well-known/assetlinks.json` and replace `PLAY_APP_SIGNING_SHA256` with the SHA-256 of the Play app-signing key (Play Console, Test and release, App integrity, App signing). Add the upload key's SHA-256 too if builds installed outside Play should open links. Serve it like Apple's file: `application/json`, https, no redirect.
- In `join/index.html`, uncomment the Android button, `PLAY_STORE_URL` and the Android half of `orderStoreButtons`, and fill in `PLAY_STORE_URL`.
- In `android/app/src/main/AndroidManifest.xml`, uncomment the https `intent-filter` for `roundsapp.net`.

### Hosting

- `/.well-known/apple-app-site-association` is served as `application/json`, over https, with no redirect (not from `www.` to the bare domain or back).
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
