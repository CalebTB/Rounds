# Store listing

Drafted in Sprint 15. These are drafts for Caleb to change before pasting into App Store Connect. Google Play's listing waits while Android is on hold.

Character limits are App Store Connect's. Each line below is under its limit.

## The words

| Field | Limit | Draft |
| --- | --- | --- |
| Name | 30 | Rounds |
| Name, if "Rounds" is taken | 30 | Rounds: Plans with Friends |
| Subtitle | 30 | Plans, RSVPs, who owes whom |
| Promotional text | 170 | Plans for your friend group in one place: events and RSVPs, birthdays, event chat, a bring list, Secret Santa, and who owes whom. |
| Keywords | 100 | friends,group,plans,rsvp,events,birthday,split,costs,secret santa,bring list,potluck,chat |
| Primary category | | Social Networking |
| Secondary category | | Lifestyle |
| Price | | Free, no in-app purchases, no ads |
| Copyright | | 2026 Caleb Byers |
| Privacy policy URL | | https://roundsapp.net/terms |
| Support URL | | https://roundsapp.net/terms. Its Questions section has the help address once `HELP_EMAIL` is filled in |

The app's own name stays `AppConfig.appName` ("Rounds"). The store name can be longer without changing the app.

## Description (up to 4,000 characters)

> Rounds keeps your friend group's plans in one place.
>
> Start a group and invite your friends with a link or a code. Then:
>
> • Make an event, or let everyone vote on a day first. See who's going, who's a maybe and who can't make it.
> • Never miss a birthday. Rounds reminds the group ahead of time.
> • Chat inside each event, so the details stay with the plan.
> • Keep a bring list, so you end up with one cake, not three.
> • Run Secret Santa. Rounds draws the names, and nobody sees anyone else's match.
> • Split costs. Rounds keeps track of who owes whom, and you pay each other back in Venmo, Cash App, Zelle or cash.
> • Subscribe to your plans from your phone's calendar.
>
> Rounds is free, has no ads, and never sells your information. You can delete your account from inside the app at any time.

The description says plainly that anyone can start a group. App Review can push back on apps that look built for one closed group, which Guideline 3.2 sends to private distribution. The terms page's first line ("a small, private app for one group of friends") reads that way. Worth softening before submission; see `privacy-answers.md`.

## Screenshots

- **iPhone, 6.9 inch display (1320 × 2868 or 1290 × 2796).** Required. Smaller iPhone sizes are scaled from these.
- **iPad, 13 inch.** Required **only if the app runs on iPad**. Today the Xcode project targets iPhone and iPad (`TARGETED_DEVICE_FAMILY = "1,2"`). Caleb's call: make it iPhone only (`1`), or add iPad screenshots and check every screen on an iPad.
- **Light and dark**, as the plan asks. One set per size, so some shots are light and some dark.

The proposed six:

1. Home with Up next and Coming up (light)
2. An event with its RSVPs and chat (light)
3. A date poll's votes (light)
4. Money: who owes whom, Settle up (dark)
5. Secret Santa after the draw (dark)
6. The bring list (light)

Taken from the simulator against the local stack, with the test people's seeded plans, so no friend's real data appears.
