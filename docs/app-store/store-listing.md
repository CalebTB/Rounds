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
| Privacy policy URL | | https://roundsapp.net/privacy (the terms page until 1.6.0) |
| Support URL | | https://roundsapp.net/help (the home page until 1.6.0) |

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

The description says plainly that anyone can start a group. App Review can push back on apps that look built for one closed group, which Guideline 3.2 sends to private distribution. The terms page's first line used to read that way, and now says "an app for friend groups" and that anyone can start a group (Sprint 15).

### For 1.6.0

Drafted at 1.6.0's release prep and brought up to date on Dec 24. The name and subtitle stay as they are. "What's New in This Version" is the release notes' "What's new" (`docs/releases/v1.6.0.md`), word for word.

Promotional text (170):

> Plans for your friend group in one place: events and RSVPs, a crew chat, secret birthday cards, a bring list, Secret Santa, and who owes whom.

Keywords (100). "Friends", "plans" and "RSVP" are left out, because the name and subtitle already have them:

> group,events,birthday,card,wishlist,gift,split,costs,secret santa,potluck,chat,poll,party,invite

Description, the list only (the lines around it stay):

> • Make an event, or let everyone vote on a day first. See who's going, who's a maybe and who can't make it.
> • Chat with your whole crew, or inside each event. React, reply, mention a friend, and turn a message into a plan.
> • Never miss a birthday. Everyone else signs a secret card, looks at the wishlist or chips in on a gift, and the card opens on the day.
> • Plan a one-off with people outside your group. Share one link, and they can answer without the app.
> • Keep a bring list, so you end up with one cake, not three.
> • Run Secret Santa. Rounds draws the names, and nobody sees anyone else's match.
> • Split costs. Rounds keeps track of who owes whom, and you pay each other back in Venmo, Cash App, Zelle or cash.
> • Subscribe to your plans from your phone's calendar.

## Screenshots

- **iPhone, 6.9 inch display (1320 × 2868 or 1290 × 2796).** Required. Smaller iPhone sizes are scaled from these.
- **No iPad screenshots.** Rounds is iPhone only (Caleb, Dec 6; `TARGETED_DEVICE_FAMILY = 1`).
- **All light** (Caleb, Dec 6).

**Taken Dec 6**, in `docs/app-store/screenshots/` at 1320 × 2868 on the iPhone 17 Pro Max simulator, status bar at 9:41:

1. `1-home.png`: Home with Up next, Coming up and Balances
2. `2-event.png`: Friendsgiving with who's coming, the bring list and chat
3. `3-chat.png`: Friendsgiving's chat
4. `4-poll.png`: the Cabin weekend date poll
5. `5-money.png`: Money, with who owes whom and the activity
6. `6-santa.png`: Secret Santa after the draw, with Riley's wish list

The captioned sets App Store Connect takes, at 6.9 and 6.3 inches, are in `docs/app-store/screenshots/app-store-assets/`. A plain 6.3-inch copy and a spare Events list shot were removed on Dec 9; both are in git history.

They were taken against the local stack, with `scripts/store_screenshots/demo_plans.sql` loaded, so no friend's real data appears. The demo chat has no emoji. The iOS 26.3 simulator draws them as boxes, though they show on a real phone.
