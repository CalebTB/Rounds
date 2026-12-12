# Sprint 17.6 · Caleb's checks

The site is live from `main`. Steps 1 to 3 need only a computer and a phone; step 4 needs a debug build.

## 1. Every address, live

On the Mac, in Terminal, paste:

```sh
for p in / /privacy /terms /help /delete-account /child-safety \
         /.well-known/apple-app-site-association /.well-known/assetlinks.json \
         /join/ABCDEFGH /no-such-page; do
  printf '%-42s ' "$p"
  curl -sI "https://roundsapp.net$p" | grep -iE '^(HTTP|content-type|x-robots-tag|location)' | tr -d '\r' | paste -sd' ' -
done
```

Expect:

- `/`, `/privacy`, `/terms`, `/help`, `/delete-account` and `/child-safety`: `HTTP/2 200`, `text/html`, and no `location` line (no redirect).
- Both `/.well-known/` files: `HTTP/2 200` and `application/json`.
- `/join/ABCDEFGH`: `HTTP/2 200` and `x-robots-tag: noindex`.
- `/no-such-page`: `HTTP/2 404`.

Cloudflare's docs don't say whether a page kept as `privacy/index.html` answers `/privacy` itself or sends it on to `/privacy/`. If any page shows `HTTP/2 308` with a `location` line, say so: the fix is to keep that page as `privacy.html` instead, which Pages serves at `/privacy` with no redirect.

## 2. The home page, on the phone and the laptop

1. Open https://roundsapp.net on the iPhone, in light. The circles spin and meet, the phone arrives and its cards cascade. Tap Going on the holiday party.
2. Scroll down: each feature card acts out its scene once (the poll picks Saturday, the names shuffle, the reply types in).
3. Reload in the same tab: the hero is already in place (once a visit).
4. Switch the phone to dark and look again; then turn on Reduce Motion and reload: nothing moves.
5. Set the largest text size and open `/`, `/privacy` and `/help`: nothing runs off the side.
6. Every page's footer reads Help, Privacy, Terms, Child safety, Delete your account, © 2026 Caleb Byers, and each link opens its page. The wordmark at the top goes home.
7. Neither store badge shows; the hero says "The app is on its way to iPhone and Android."
8. Paste https://roundsapp.net into a message: the preview shows the Rounds image.
9. Open the same pages on the laptop, light and dark.

## 3. The invite page

Open an invite link from the app on the phone. The page looks as before, with the new footer at the bottom. On an Android phone, "Get Rounds for Android" still shows.

## 4. The Privacy policy row (Part C)

1. Build a debug build with `WEB_BASE=https://roundsapp.net` in `.env.json`.
2. Sign in as any test person, open Profile, then Settings: Help and contact, Privacy policy, Terms.
3. Tap Privacy policy: the browser opens https://roundsapp.net/privacy, titled "Privacy policy". Tap Terms: `/terms`.
4. At the largest text size, both rows read whole.

## Later, when a store link goes public

- **App Store:** add Apple's badge as `web/badges/app-store.svg` and fill in `APP_STORE_URL` in `web/js/site.js` (`web/README.md`, Store buttons). Then the badge on `/` opens the App Store page, and so does the invite page's iPhone button.
- **Google Play production:** add Google's badge as `web/badges/google-play.png` and set `PLAY_PUBLIC` to `true`. The trademark line shows in the footer with it.
- **App Store Connect,** with the next iOS version: Privacy Policy URL `https://roundsapp.net/privacy`, Support URL `https://roundsapp.net/help`.
