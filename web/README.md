# web

The pages that live on Rounds' domain, drafted in Sprint 11 (decision 1) for
when the domain is bought. Nothing here is hosted yet.

| Page | Served at | What it is |
| --- | --- | --- |
| `terms/index.html` | `<domain>/terms` | Terms and privacy, one page. Settings' "Terms and privacy" row opens it once `WEB_BASE` is set |
| `delete-account/index.html` | `<domain>/delete-account` | How to have your account deleted without the app |

Before hosting, Caleb:

- reads both pages and changes what he wants (they are drafts, not legal advice);
- replaces `HELP_EMAIL` in both with the Help and contact address, the same one that goes in `AppConfig.helpEmail`;
- sets the date at the top of the terms.

The calendar feed moves to `<domain>/ics/<token>.ics` when the domain points at the `ics` function.

## Sprint 13: invite links

| File | Served at | What it is |
| --- | --- | --- |
| `join/index.html` | `<domain>/join/<CODE>` | The web invite page, for a phone without the app. One page for every code: the host rewrites `/join/*` to it |
| `.well-known/apple-app-site-association` | `<domain>/.well-known/apple-app-site-association` | Lets the iPhone app open `/join/*` and `/auth` links |
| `.well-known/assetlinks.json` | `<domain>/.well-known/assetlinks.json` | Lets the Android app open them |

To try the invite page without a host, open `web/join/index.html?code=ABCDEF` in a browser. With no code in the path it reads `?code=`. Until `SUPABASE_URL` is filled in it shows the generic page with the code and doesn't call Supabase.

### Fill in before hosting

- `join/index.html`, the constants at the top of the script: `SUPABASE_URL` (`https://<ref>.supabase.co`), `SUPABASE_PUBLISHABLE_KEY` (the project's publishable key, `sb_publishable_…`; it is meant to be public, but never put the secret or service key here), `APP_STORE_URL` and `PLAY_STORE_URL`.
- `.well-known/apple-app-site-association`: replace `TEAM_ID` with the Apple Developer Team ID.
- `.well-known/assetlinks.json`: replace `PLAY_APP_SIGNING_SHA256` with the SHA-256 of the Play app-signing key (Play Console, Test and release, App integrity, App signing). Add the upload key's SHA-256 too if builds installed outside Play should open links.

### Hosting

- `/.well-known/apple-app-site-association` is served as `application/json`, over https, with no redirect (not from `www.` to the bare domain or back). The same for `assetlinks.json`.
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

Android, `android/app/src/main/AndroidManifest.xml`, inside the main `<activity>`, beside the `rounds://` filter:

```xml
            <intent-filter android:autoVerify="true">
                <action android:name="android.intent.action.VIEW"/>
                <category android:name="android.intent.category.DEFAULT"/>
                <category android:name="android.intent.category.BROWSABLE"/>
                <data android:scheme="https" android:host="<domain>" android:pathPrefix="/join"/>
                <data android:scheme="https" android:host="<domain>" android:path="/auth"/>
            </intent-filter>
```

Then:

- `.env.json`: set `"WEB_BASE": "https://<domain>"`.
- Supabase project, Authentication, URL Configuration: add `https://<domain>/auth` to the redirect URLs.
