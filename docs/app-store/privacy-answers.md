# Privacy answers

Drafted in Sprint 15 from what the code sends and keeps. These are drafts for Caleb to check against the live app before answering. They aren't legal advice.

## What leaves the phone

| Data | Where it goes | Why |
| --- | --- | --- |
| Email address | Supabase Auth; Resend sends the sign-in email | Sign-in |
| Apple sign-in (a relay or real email, and Apple's user id) | Supabase Auth | Sign-in |
| First name, birthday (year optional), profile photo | Supabase | The profile the group sees |
| Venmo, Cash App and Zelle details | Supabase | Pay links on Settle up |
| Events, RSVPs, date votes, chat messages, bring-list claims, Secret Santa wish lists, costs and shares, group photo | Supabase | The group's plans |
| Reports (with the reported message's words) and blocks | Supabase | Safety (Guideline 1.2) |
| Push token and the phone's time zone | Supabase; Firebase Cloud Messaging and Apple's push service send the pushes | Notifications and reminders on time |
| A Turnstile token (Cloudflare reads the device and network to tell a person from a bot) | Cloudflare, then checked by Supabase | Stopping automated sign-ups |
| From 2.0, with Rounds+: the words typed into address search, the country the phone is set to and, once each time the Where sheet is searched, the group's last address | Rounds' server function `place-search`, which asks Geoapify. Geoapify gets no name and no account, and our server's network address in place of the phone's. Rounds stores and logs none of it; Geoapify says it generally deletes requests within 24 hours | Finding an address by street or place name |

Kept only on the phone: the session (Keychain), saved chat copies and, from Sprint 15, Home's saved plans (shared preferences, cleared at sign-out and Delete account), and the Appearance choice.

There's no analytics, no crash reporting, no advertising SDK, and no tracking across other companies' apps or sites.

## Apple: App Privacy (App Store Connect)

**Do you or your third-party partners collect data from this app?** Yes.

**Tracking:** No data is used to track.

Every type below is **linked to the user**, **not used for tracking**, and its only purpose is **App Functionality**.

| Apple's category | Type | Why it's declared |
| --- | --- | --- |
| Contact Info | Name | First name |
| Contact Info | Email Address | Sign-in |
| Contact Info | Phone Number | The Zelle field takes a phone or an email (Caleb, Dec 6) |
| User Content | Photos or Videos | Profile and group photos |
| User Content | Emails or Text Messages | Event chat. Apple's type covers in-app messages |
| User Content | Other User Content | Events, RSVPs, votes, wish lists, bring list, reports |
| Financial Info | Other Financial Info | Pay-link handles, and the costs and shares owed |
| Identifiers | User ID | The account id |
| Identifiers | Device ID | The push token. Declaring it is the cautious reading |
| Other Data | Other Data Types | Birthday, time zone |

**To add before 2.0 is sent to App Review** (places-1, `docs/sprints/places-plan.md`, amendment 1; Caleb enters it in App Store Connect):

| Apple's category | Type | How it's declared | Why |
| --- | --- | --- | --- |
| Search History | Search History | **Not linked to the user**, not used for tracking, App Functionality only | What is typed into address search goes to Geoapify through Rounds' server, with no name or account. Rounds keeps none of it, but Geoapify can hold a request for a day, so declaring it is the cautious reading |

**Not declared:** location (only the time zone, which isn't location to Apple; address search never asks where the phone is, and leans on the group's last address instead), contacts, browsing history, usage data, diagnostics, purchases, health and sensitive info.

**Entered in App Store Connect on Dec 6.** All ten types above are set to App Functionality only, linked to the user, and not used for tracking. The privacy policy URL is `https://roundsapp.net/terms`.

**Decided by Caleb, Dec 6:**
- **Turnstile:** nothing extra is declared. Cloudflare uses device and network signals only to answer the challenge in real time, so Apple's definition of "collect" doesn't apply, and Device ID is already declared for push.
- **Zelle details:** Contact Info › Phone Number is declared, because the field is labelled "Zelle phone or email".

**Still for Caleb to check:**
- **`NSContactsUsageDescription`** is in `ios/Runner/Info.plist`, but the app never reads contacts (Sprint 5, decision 30). Reviewers sometimes ask about a permission string with no feature behind it.
- **The privacy manifest.** The app target has no PrivacyInfo.xcprivacy file of its own. The plugins ship theirs, and the app's own code calls no required-reason API directly beyond what the plugins cover. Xcode's privacy report (Organizer, Generate Privacy Report on the archive) confirms it before upload.

## Google Play: Data safety

Waits for Android. Drafted so it's ready.

- **Collected:** Personal info (name, email address); Financial info (other financial info); Messages (other in-app messages); Photos and videos (photos); App activity (other user-generated content); Device or other IDs.
- **Collected, from 2.0** (places-1): App activity (in-app search history), for App functionality, not required: what is typed into address search, sent through Rounds' server to Geoapify and not kept by Rounds.
- **Shared with third parties:** none. Service providers acting for Rounds (Supabase, Firebase, Resend, Cloudflare and, from 2.0, Geoapify) don't count as sharing.
- **Required or optional:** name and email are required; photos, birthday and pay details are optional.
- **Encrypted in transit:** yes.
- **Data deletion:** in the app (Your profile › Settings › Delete account), and on the web at https://roundsapp.net/delete-account. The form asks for both.

## The terms page

`web/terms/index.html` is the privacy policy that both stores link to. Done in Sprint 15 (Caleb, Dec 6):
- the help address and the date, December 6, 2026;
- the providers it left out: Resend, Cloudflare Turnstile and Sign in with Apple;
- the first line, now "an app for friend groups", and anyone can start a group (Guideline 3.2, see `store-listing.md`);
- a zero-tolerance line for objectionable content, with Report, Block and reports read within 24 hours (Guideline 1.2, see `reports.md`).
