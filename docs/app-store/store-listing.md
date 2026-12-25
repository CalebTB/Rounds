# Store listing

The words on the App Store page, word for word, brought up to date for 1.6.0 on Dec 25, 2026. Version 1.5.0's page and the 1.6.0 draft were read in App Store Connect that day, and these are its words with 1.6.0's features added. Change them here and in App Store Connect together. Google Play's listing waits while Android is on hold.

Character limits are App Store Connect's. Each text below is under its limit.

## The words

| Field | Limit | On the page |
| --- | --- | --- |
| Name | 30 | Rounds: Plans with Friends |
| Subtitle | 30 | Plans, RSVPs, who owes whom |
| Primary category | | Social Networking |
| Secondary category | | Lifestyle |
| Price | | Free, no in-app purchases, no ads |
| Copyright | | 2026 Caleb Byers |
| Marketing URL | | https://roundsapp.net |
| Privacy policy URL | | https://roundsapp.net/privacy (the terms page until 1.6.0) |
| Support URL | | https://roundsapp.net/help (the home page until 1.6.0) |

The app's own name stays `AppConfig.appName` ("Rounds"). The store name can be longer without changing the app.

"What's New in This Version" is the release notes' "What's new" (`docs/releases/v1.6.0.md`), word for word.

### Promotional text (170)

```text
Not another shared calendar. Rounds gets your friend group's plans made: RSVPs, a crew chat, secret birthday cards, bring lists, Secret Santa and who owes who.
```

### Keywords (100)

"Friends", "plans" and "RSVP" are left out, because the name and subtitle already have them.

```text
group,events,birthday,card,wishlist,gift,split,costs,secret santa,potluck,chat,calendar,invite,party
```

### Description (4,000)

```text
A shared calendar shows you when everyone's busy. Rounds gets the plan made, then handles everything that comes with it.

There's no calendar to sync and no sharing your whole week. Start a group, invite your friends with a link or a code, and your crew's plans live in one place.

MAKE THE PLAN
Create an event, or put a few days to a vote and go with the one that works. Everyone answers Going, Maybe or Can't go, so you always know who's in. If someone hasn't answered, a nudge does the asking for you.

ONE CHAT FOR THE WHOLE CREW
Talk with your whole group, not just about one event. Ask who's free, take a poll, and turn a message into a plan. Each event has its own chat too, so the details stay with it. Event chats clear themselves 7 days after the event.

NEVER MISS A BIRTHDAY
Rounds reminds the group ahead of time. Two weeks before the day, everyone but the birthday person can sign a secret card, look at their wishlist and chip in on a gift. The card opens on the day.

KNOW WHO'S BRINGING WHAT
Add a bring list to any event. Friends claim what they're bringing, so you don't end up with five bags of chips and no ice.

SPLIT THE COST
Add what you paid and who it's split between. Rounds keeps track of who owes who, and when someone's slow to pay, you can nudge them with a tap.

INVITE PEOPLE OUTSIDE THE GROUP
Make a one-off event and share one link. Guests can answer on the web, without the app or an account, and they see that event and nothing else.

RUN YOUR SECRET SANTA
Set a spending limit, add wish lists and let Rounds draw the names. Nobody can see who got who, not even the host.

JUST YOUR CREW
Your group is private. There's no feed to scroll, no followers and no public profile. Just your friends and what you're doing next.
```

The description says plainly that a person starts their own group. App Review can push back on apps that look built for one closed group, which Guideline 3.2 sends to private distribution.

## Screenshots

- **iPhone, 6.9 inch display (1320 × 2868 or 1290 × 2796).** Required. Smaller iPhone sizes are scaled from these.
- **No iPad screenshots.** Rounds is iPhone only (Caleb, Dec 6; `TARGETED_DEVICE_FAMILY = 1`).
- **All light** (Caleb, Dec 6).

**For 1.6.0**, taken on Dec 24 with `scripts/store_screenshots/take.sh` on the iPhone 17 Pro Max simulator, status bar at 9:41. The screens run on the app's own made-up people, so no friend's real data appears. The captioned set, in the store's order, is in `docs/app-store/screenshots/app-store-assets/`, at 6.9 inches (1320 × 2868) and 6.3 inches (1206 × 2622):

| File | Screen | Caption |
| --- | --- | --- |
| `01-home.png` | Home, with a birthday plan | Plans, birthdays and who owes who |
| `02-crew-chat.png` | The crew chat, with a headcount | One chat for the whole crew |
| `03-birthday-plan.png` | A birthday plan | Never miss a birthday |
| `04-birthday-card.png` | The opened birthday card | A card signed by everyone |
| `05-event.png` | Friendsgiving, with the bring list | See who's coming and what to bring |
| `06-poll.png` | A date poll | Find a day everyone can do |
| `07-money.png` | Money | Split the cost, skip the awkward |
| `08-secret-santa.png` | Secret Santa after the draw | Secret Santa, wish list and all |

The same folder has the header and the picture for search results, which shares the header's art and says "Get your plans out of the group chat" (Caleb, Dec 25). The raw shots are in `docs/app-store/screenshots/raw-1.6.0/`, with a spare of an event's chat. The sets for 1.0 to 1.5 are in git history.
