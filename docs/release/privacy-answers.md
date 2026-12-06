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
| User Content | Photos or Videos | Profile and group photos |
| User Content | Emails or Text Messages | Event chat. Apple's type covers in-app messages |
| User Content | Other User Content | Events, RSVPs, votes, wish lists, bring list, reports |
| Financial Info | Other Financial Info | Pay-link handles, and the costs and shares owed |
| Identifiers | User ID | The account id |
| Identifiers | Device ID | The push token. Declaring it is the cautious reading |
| Other Data | Other Data Types | Birthday, time zone |

**Not declared:** location (only the time zone, which isn't location to Apple), contacts, browsing history, usage data, diagnostics, purchases, health and sensitive info.

**For Caleb to check:**
- **Turnstile.** Cloudflare handles device and network signals only to answer the challenge in real time. If that holds for the plan Rounds is on, Apple's definition of "collect" doesn't apply. If Cloudflare keeps it, add Identifiers or Diagnostics.
- **Zelle details** may be a phone number. If so, consider Contact Info › Phone Number as well.
- **`NSContactsUsageDescription`** is in `ios/Runner/Info.plist`, but the app never reads contacts (Sprint 5, decision 30). Reviewers sometimes ask about a permission string with no feature behind it.
- **The privacy manifest.** The app target has no PrivacyInfo.xcprivacy file of its own. The plugins ship theirs, and the app's own code calls no required-reason API directly beyond what the plugins cover. Xcode's privacy report (Organizer, Generate Privacy Report on the archive) confirms it before upload.

## Google Play: Data safety

Waits for Android. Drafted so it's ready.

- **Collected:** Personal info (name, email address); Financial info (other financial info); Messages (other in-app messages); Photos and videos (photos); App activity (other user-generated content); Device or other IDs.
- **Shared with third parties:** none. Service providers acting for Rounds (Supabase, Firebase, Resend, Cloudflare) don't count as sharing.
- **Required or optional:** name and email are required; photos, birthday and pay details are optional.
- **Encrypted in transit:** yes.
- **Data deletion:** in the app (Your profile › Settings › Delete account), and on the web at https://roundsapp.net/delete-account. The form asks for both.

## The terms page

`web/terms/index.html` is the privacy policy that both stores link to. Before submission:
- Fill in `HELP_EMAIL` and the date. These are the README's own steps.
- **Add the providers it leaves out.** "Who sees it" names Supabase, Firebase and Apple's push service, but not:
  - Resend, which sends the sign-in email;
  - Cloudflare Turnstile, which runs the sign-in check;
  - Sign in with Apple.
- **Consider changing the first line**, "a small, private app for one group of friends", to "for your group of friends", for the reason in `store-listing.md`.
