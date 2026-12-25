# Submitting to the App Store

The steps from here to App Review, in order. Drafted in Sprint 15. A step marked **Caleb** is a dashboard, account or store step that only Caleb can do.

## 1. Before the build

1. **Caleb: make the app record.** In App Store Connect › Apps › +, choose New App:
   - platform iOS;
   - name (see `store-listing.md`);
   - language English (U.S.);
   - bundle ID `com.calebbyers.rounds`;
   - a SKU such as `rounds-ios`.

   The record's **Apple ID** (a number, under App Information) is `APP_STORE_ID`. Put it in `.env.live.json`. Also put `https://apps.apple.com/app/id<that number>` in the `APP_STORE_URL` constant in `web/js/site.js`, and add Apple's badge as `web/badges/app-store.svg` (`web/README.md`, Store buttons).

   **Done Dec 6.** "Rounds" was taken, so the store name is **Rounds: Plans with Friends**. The Apple ID is `6843744265`, and the store link is `https://apps.apple.com/app/id6843744265`. `APP_STORE_ID=6843744265` goes in `.env.live.json` before the release build. `APP_STORE_URL` in `web/index.html` and `web/join/index.html` waits until Release This Version (section 4). Until then the link leads nowhere, and both pages keep saying "Coming soon".
2. **iPhone only** (Caleb, Dec 6). The project targets iPhone alone (`TARGETED_DEVICE_FAMILY = 1`), so App Store Connect asks for no iPad screenshots. iPad owners can still install it; it runs phone-sized on their screen.
3. **The web pages.** Done in Sprint 15: `help@roundsapp.net` in both pages and `AppConfig.helpEmail`, the terms dated December 6, 2026, and the wording for Guidelines 1.2 and 3.2 (`privacy-answers.md`).
4. **Caleb: live Supabase.**
   - No test people on live: a read-only check on Dec 9 found none. If they are ever there again, `scripts/review/remove_test_people.sql` in the live project's SQL editor removes them and leaves Apple's reviewer and its demo friends untouched.
   - Check the reviewer's account signs in on live with CAPTCHA on.
   - Give the reviewer a real-looking Home. Run `scripts/review/reviewer_demo.sql` in the live project's SQL editor, after typing the reviewer's email at its top. It makes "The Usuals" with six demo friends who are profiles only (they can never sign in), and the same week of plans as the store screenshots. It refuses any other account and can be run again. Run it again shortly before submitting, so the dates are fresh (Caleb, Dec 6: demo friends rather than the test people, who get deleted).
   - Auth settings: Site URL `https://roundsapp.net`, minimum password length 8, and leaked-password protection, if the plan has it.
   - Push this sprint's work if it adds a migration. Sprint 15 adds none, so `app_config` already has `min_app_version_ios` at `1.0.0`.
5. **Caleb: the Apple key for Delete account.** In the Apple Developer portal, under Keys, make a key with Sign in with Apple enabled for `com.calebbyers.rounds`. Set the four secrets and deploy `apple-revoke`, as `supabase/functions/apple-revoke/README.md` says. Without it, deleting an Apple account doesn't revoke Apple's token (Guideline 5.1.1(v)).
6. **Version.** `pubspec.yaml` says `1.6.0+3`. Every upload needs a higher build number (the part after `+`). The first App Store version was `1.5.0`; an update also needs "What's New in This Version", from its release notes.
7. **Export compliance.** Rounds uses only the phone's standard encryption (HTTPS and the Keychain), which is exempt. `ios/Runner/Info.plist` has `ITSAppUsesNonExemptEncryption` = `NO` (Dec 6), which answers the question on every upload.

## 2. Build and upload

**The SDK.** Apple takes builds made with Xcode 26 and the iOS 26 SDK or later. From [April 2027](https://developer.apple.com/news/?id=k1mtkt1k) it needs the iOS 27 SDK, so an upload from Xcode 26 gets warning 90725. 1.6.0 is built with Xcode 26.3, and the release after it moves to Xcode 27, which needs macOS 26.6 or later (Caleb, Dec 24).

1. Build the release archive against live, with every build-time setting. `.env.live.json` must hold:
   - `SUPABASE_URL`, `SUPABASE_PUBLISHABLE_KEY`, `WEB_BASE`;
   - `TURNSTILE_SITE_KEY`, `REVIEWER_EMAIL`, `APP_STORE_ID`;
   - the Firebase keys.

   ```bash
   flutter build ipa --release --dart-define-from-file=.env.live.json \
     --obfuscate --split-debug-info=symbols/<version>+<build>
   ```

   `--obfuscate` hides the app's own names in the build (review S-07, Sprint 16.7). The names go to `symbols/<version>+<build>/` instead, for example `symbols/1.5.0+2/`, which is git-ignored and stays on the Mac that built it. Keep that folder for as long as the build is out: a crash's stack from an obfuscated build reads only through it, with `flutter symbolize -i <stack file> -d symbols/<version>+<build>/app.ios-arm64.symbols`.

2. Upload `build/ios/ipa/*.ipa` with Apple's Transporter app, or open the archive in Xcode's Organizer and choose Distribute App › App Store Connect. In the Organizer, Generate Privacy Report first (`privacy-answers.md`).
3. **TestFlight, internal.** Once the build finishes processing, install it from TestFlight on Caleb's iPhone. This is the real release build, so "Sign in as" is gone. Check:
   - email sign-in;
   - Apple sign-in;
   - the reviewer's sign-in;
   - starting a group;
   - deleting an Apple account: Apple's sheet shows, then the account is gone, and Settings › Apple ID › Sign in with Apple no longer lists Rounds;
   - No connection, in airplane mode on a fresh install.

## 3. The App Store Connect page

1. **App Information:** subtitle, categories, content rights (no third-party content), and the age rating questionnaire. Answer it honestly for a social app with chat between friends: user-generated content and messaging are yes, and the rest are no.

   **Done Dec 6.** Subtitle "Plans, RSVPs, who owes whom", Social Networking then Lifestyle, no third-party content. Apple calculated **4+**, and Caleb kept it with no override.

   An update also needs three newer questions answered: [social media capabilities](https://developer.apple.com/news/?id=tlur8uvi), and [Shared Location, and Dating and Relationships](https://developer.apple.com/news/?id=yxkh08us). Rounds has no feed, never reads the phone's location and isn't for dating, so the suggested answer to each is no.
2. **Pricing and Availability:** free, in the countries Caleb wants.

   **Done Dec 6.** Free, in the **United States and Canada** only (Caleb). The pay links are US services and the app is English only, and the EU would need a public trader-status declaration first. Countries can be added later without a new review. Apple silicon Mac and Vision Pro availability are **off**, since the app is iPhone only and untested on either.
3. **App Privacy:** the privacy policy URL and the answers in `privacy-answers.md`.

   **Done and published Dec 6.**
4. **The version page (1.0.0):** screenshots, promotional text, description, keywords, support URL, copyright, and the build from TestFlight.

   **Text done Dec 6.**
   - The promotional text, description and keywords come from `store-listing.md`.
   - Support and marketing URLs are both `https://roundsapp.net`. The home page now has the Help, Terms and Delete-account links, so it replaces the terms page as the support link.
   - The version is changed from Apple's default "1.0" to **1.0.0**, to match `pubspec.yaml`.
   - The copyright is "2026 Caleb Byers".
   - The reviewer notes below are entered, and the release is set to **manual**.

   Still to do: the screenshots, the build, the demo account's sign-in, and the contact details.
5. **App Review Information:**
   - sign-in required: yes, with the reviewer's email and password. That account must already be in a group with a few events, so the reviewer sees a real Home;
   - contact: Caleb's name, phone and email;
   - notes, drafted below.
6. **Version Release:** manual release, so Caleb picks the moment after approval.

### Notes for the reviewer (draft)

> Rounds is for planning with a group of friends. The demo account is already in a group with sample events.
>
> - Anyone can start their own group: sign up, then choose Start a group.
> - Report and Block: open Crew, tap a person, then the More menu. A chat message can be reported from its menu (long-press). Reports are read within 24 hours.
> - Delete account: tap your photo, then Settings › Delete account.
> - Sign-in uses an emailed link or code, Sign in with Apple, or the password on the demo account.
> - Rounds never moves money. It only records who owes whom; people pay each other in other apps.

**Add for 1.6.0** (Dec 24). The last line holds for ten days after `scripts/review/reviewer_demo.sql` is run:

> New in 1.6: a crew chat for the whole group, secret birthday cards with a wishlist and a gift chip-in, and one-off events with a web page for guests.
>
> - The crew chat can be moderated the same way as event chats: hold a message to report it, and block a person from their profile.
> - A gift chip-in only records who said they paid. Friends pay the organizer in their own payment app. Rounds never handles money, and nothing digital is sold.
> - A guest can answer an invite at roundsapp.net without an account.
> - In the demo group, Alex's birthday is coming up, so Home shows a card to sign.

## 4. Submit and wait

1. Choose Add for Review, then Submit to App Review. Most reviews finish within a day or two.
2. A question or rejection arrives in App Store Connect's App Review messages. Answer there. A fix needs a new build with a higher build number.
3. Once approved, choose Release This Version.

## 5. After release

- Check `https://roundsapp.net/join/<code>` shows the App Store button with the real link.
- From now on, raising the minimum version in `app_config` sends older builds to Update required. Raise it only once the newer build is live in the store.
- Google Play, once Android is back: the Data safety answers in `privacy-answers.md`, a closed test with at least 12 testers for 14 days, then the application for production access.
