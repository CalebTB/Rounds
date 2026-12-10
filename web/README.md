# web

The pages that live on Rounds' domain, drafted in Sprint 11 (decision 1) for
when the domain is bought. Nothing here is hosted yet.

| Page | Served at | What it is |
| --- | --- | --- |
| `index.html` | `<domain>/` | The home page (Sprint 15): what Rounds is, the App Store button once `APP_STORE_URL` is filled in (until then "Coming soon"), and links to the terms, help and account deletion |
| `terms/index.html` | `<domain>/terms` | Terms and privacy, one page. Settings' "Terms and privacy" row opens it once `WEB_BASE` is set |
| `delete-account/index.html` | `<domain>/delete-account` | How to have your account deleted without the app |

Both pages are hosted (Sprint 15). They aren't legal advice. When the terms change, update the date at the top. Both say `help@roundsapp.net`, the same address as `AppConfig.helpEmail`.

The calendar feed is `<domain>/ics/<token>.ics` once `WEB_BASE` is set. `web/_redirects` sends `/ics/*` to the `ics` function at the Supabase project's address with a 302, since Pages can't proxy to another domain (Sprint 14.5). If the project ever moves, change that line.

## Sprint 13: invite links

| File | Served at | What it is |
| --- | --- | --- |
| `join/index.html` | `<domain>/join/<CODE>` | The web invite page, for a phone without the app. One page for every code: the host rewrites `/join/*` to it |
| `.well-known/apple-app-site-association` | `<domain>/.well-known/apple-app-site-association` | Lets the iPhone app open `/join/*` and `/auth` links |
| `.well-known/assetlinks.json` | `<domain>/.well-known/assetlinks.json` | Lets the Android app open `/join/*` and `/auth` links (Dec 10) |

To try the invite page without a host, open `web/join/index.html?code=ABCDEF` in a browser. With no code in the path it reads `?code=`. Until `SUPABASE_URL` is filled in it shows the generic page with the code and doesn't call Supabase.

### Fill in before hosting

- `join/index.html`, the constants at the top of the script: `SUPABASE_URL` (`https://<ref>.supabase.co`), `SUPABASE_PUBLISHABLE_KEY` (the project's publishable key, `sb_publishable_…`; it is meant to be public, but never put the secret or service key here), and `APP_STORE_URL`.
- `.well-known/apple-app-site-association`: filled in with the Team ID `8BMWV7FR7N` (Dec 4).

### Android

Android was on hold from Dec 4 to Dec 10, when Rounds 1.5.1 went to Google Play's closed test track (Alpha) with Play App Signing. App Links came back after it:

- `.well-known/assetlinks.json` (moved here from `android/app-links/`) holds the SHA-256 of the Play app-signing key, from Play Console, Test and release, App signing. Google re-signs every build installed from Play with that key. The upload key isn't listed, so a build installed outside Play opens links in the browser, not the app; add its SHA-256 to `sha256_cert_fingerprints` if that should change. `_headers` serves the file as `application/json`.
- `join/index.html` shows "Get Rounds for Android" with `PLAY_STORE_URL`, first and primary on an Android phone. While `APP_STORE_URL` is still a placeholder and the iPhone button hidden, other phones and computers don't see it either. Until the app is in production, that store page opens only for testers who have opted in to the closed test.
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
