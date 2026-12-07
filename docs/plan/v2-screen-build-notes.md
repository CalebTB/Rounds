# Rounds V2 screen plan and build notes

> Mirror of the claude.ai doc "Rounds V2 Screen Plan" (revision 156, copied Dec 6, 2026).
> The doc is the source. Don't edit this file by hand: when the doc changes, replace this file with a fresh copy.
>
> Board names here are the canvas names. `design/INDEX.md` maps each screen to its file in this repo.

Dec 2, 2026 · Caleb

## How this plan works

v2 is eight sets of screens, in the order of the [Vision & Roadmap](https://claude.ai/artifact/2J5cVh4y58yv2e9paf1XuM). It runs the way the MVP Screen Plan did: one set at a time, you give the direction for each screen, I draw it on a V2 page of the [design canvas](https://claude.ai/artifact/PcCUUX7VV5AyqSTn5pH5Vr), and a screen is Final only when you say so.

Four things carry over from the MVP.

- **The MVP boards are the base.** Where v2 changes a screen that exists (Home, Create event, the event page), the board is a new version of the MVP board, not a new design.
- **The design system stays as approved.** Same colors, type, spacing and components. A component v2 needs is added to the system first, then used.
- **The parked boards are starting points.** The groups home, the group switcher, "Save as a tradition" and the gift pool are already on the canvas from before the MVP was cut down.
- **Light first.** Dark and motion follow as their own passes once the light screens are Final.

Five things the roadmap lists under v2 are already in the MVP: Find a date, the Bring list, the invite link and QR, RSVP nudges, and the Money tab with pay links. v2 extends those screens and does not redraw them.

The status column uses three words: Not started, Drawn (on the canvas, waiting on you) and Final.

## Decide first

One choice comes before set 1, because every other v2 screen sits inside it: how you move between groups, and where one-off events live. Three options were drawn on the V2 page, and A was picked.

| Option | How you move between groups | Where one-offs live | Do groups mix? | Status |
| --- | --- | --- | --- | --- |
| **A · Group selector** (your idea) | A selector in the top bar names the group you're in. Tapping it drops down your groups. The tabs stay and show only that group | "One-offs" is one more choice in the same dropdown, under the groups | No | Final |

On the canvas, [V2 page](https://claude.ai/artifact/PcCUUX7VV5AyqSTn5pH5Vr#page-v2):

- [Home](https://claude.ai/artifact/PcCUUX7VV5AyqSTn5pH5Vr#artboard-V2SelectorHome) and [Group selector, open](https://claude.ai/artifact/PcCUUX7VV5AyqSTn5pH5Vr#artboard-V2SelectorOpen)
- Inside a one-off: the [Event](https://claude.ai/artifact/PcCUUX7VV5AyqSTn5pH5Vr#artboard-V2OneOffInside), [Guests](https://claude.ai/artifact/PcCUUX7VV5AyqSTn5pH5Vr#artboard-V2OneOffGuests), [Money](https://claude.ai/artifact/PcCUUX7VV5AyqSTn5pH5Vr#artboard-V2OneOffMoney) and [Settings](https://claude.ai/artifact/PcCUUX7VV5AyqSTn5pH5Vr#artboard-V2OneOffSettings) tabs

**Decided ****and approved ****Dec 2: option A, the group selector.** In the dropdown each group shows its next event, and one-offs are listed by name under their own One-offs heading. Picking a one-off switches you into it the same way picking a group does: [One-off, Event tab](https://claude.ai/artifact/PcCUUX7VV5AyqSTn5pH5Vr#artboard-V2OneOffInside). Options B (a groups list with Coming up on top) and C (a groups list with a One-offs section) were drawn, not picked, and taken off the canvas on Dec 2.

Picking an option leaves four smaller calls, which the boards show one answer to.

- [ ] **One-offs have no crew.** With One-offs picked in option A, the Crew tab has nothing to show. Decided Dec 2: inside a one-off there are four tabs, Event, Guests, Money and Settings. See all under Who's coming switches to Guests, and the Costs row switches to Money.
- [ ] **One group, nothing to switch to.** Does someone in one group and no one-offs see the selector at all? Drawn as: the Rounds wordmark stays until there is a second thing to pick.
- [ ] **Starting or joining another group.** Decided Dec 2: the bottom of the dropdown is the only place to start or join a group.
- [ ] **The bell.** Notifications can't be per group without being missed, so the bell stays one list and each row names its group.

## 1. Multiple groups

Seven screens. The first two are the group selector picked in Decide first.

| Screen | Start from | For v2 | Status |
| --- | --- | --- | --- |
| Home, in several groups | MVP Home, parked Multi-group A and B | Home with the group selector, with its loading, offline and couldn't-load states | Final |
| Moving between groups | Parked Multi-group B, Motion 18 | The dropdown from the top bar. The group you were last in opens next time | Final |
| Start or join another group | MVP Join or start a group | The same screen, reached from inside the app, with a way back | Final |
| Opened an invite link, already in a group | MVP Opened an invite link | "Join The Usuals" for someone signed in. It adds the group and doesn't replace one | Final |
| Notifications, several groups | MVP Notifications | One list. Each row names its group, and tapping a row switches to that group | Final |
| Group Settings tab | MVP Manage group | A fifth tab in every group, and the only Settings in the app. This group: details, Mute, Leave. You: profile and pay links, your groups, notifications and account. One-offs have the same tab | Final |
| You, in several groups | MVP You | One profile for every group, opened from the Settings tab. Your groups is its own list; tapping a group switches to its Settings tab | Final |

All of set 1 was approved on Dec 2. On the canvas, under "1 · Multiple groups":

- **Home and the selector:** [Home](https://claude.ai/artifact/PcCUUX7VV5AyqSTn5pH5Vr#artboard-V2SelectorHome), [Group selector, open](https://claude.ai/artifact/PcCUUX7VV5AyqSTn5pH5Vr#artboard-V2SelectorOpen), [loading](https://claude.ai/artifact/PcCUUX7VV5AyqSTn5pH5Vr#artboard-V2HomeLoading), [offline](https://claude.ai/artifact/PcCUUX7VV5AyqSTn5pH5Vr#artboard-V2HomeOffline), [couldn't load](https://claude.ai/artifact/PcCUUX7VV5AyqSTn5pH5Vr#artboard-V2HomeError)
- **The other tabs:** [Events](https://claude.ai/artifact/PcCUUX7VV5AyqSTn5pH5Vr#artboard-V2TabEvents), [Crew](https://claude.ai/artifact/PcCUUX7VV5AyqSTn5pH5Vr#artboard-V2TabCrew), [Money](https://claude.ai/artifact/PcCUUX7VV5AyqSTn5pH5Vr#artboard-V2TabMoney), [Settings](https://claude.ai/artifact/PcCUUX7VV5AyqSTn5pH5Vr#artboard-V2ManageMute)
- **Off the tabs:** [Your profile](https://claude.ai/artifact/PcCUUX7VV5AyqSTn5pH5Vr#artboard-V2You), [Your groups](https://claude.ai/artifact/PcCUUX7VV5AyqSTn5pH5Vr#artboard-V2YouGroups), [Notifications](https://claude.ai/artifact/PcCUUX7VV5AyqSTn5pH5Vr#artboard-V2Inbox), [Start or join another group](https://claude.ai/artifact/PcCUUX7VV5AyqSTn5pH5Vr#artboard-V2GroupAdd), [Invite link, already in a group](https://claude.ai/artifact/PcCUUX7VV5AyqSTn5pH5Vr#artboard-V2InviteJoin)

**Build notes for the group selector** (approved Dec 2)

- The selector sits in the top bar where the wordmark was, on every tab. It names the group or one-off you're in.
- Someone in one group with no one-offs has nothing to switch to and keeps the wordmark.
- Tapping it drops down your groups, then your one-offs by name, then Start or join a group. Each row shows what's next there, and a number when something is waiting on you.
- Picking a group changes every tab to that group. Nothing from another group shows. A group has five tabs: Home, Events, Crew, Money and Settings. Settings is the only Settings in the app: this group first (its details, Mute, Leave), then You (profile and pay links, your groups, notifications and account). The profile circle is gone from the top bar, and the Crew tab loses its settings button.
- Picking a one-off switches into it the same way. Inside there are four tabs: Event, Guests, Money and Settings. Settings is where a one-off is muted. See all under Who's coming switches to Guests, and the Costs row switches to Money.
- The app opens in the group or one-off you were last in.

**Build notes for the rest of set 1** (approved Dec 2)

- Home's loading, offline and couldn't-load states are the MVP's, with the selector in the top bar. Offline, the selector still opens and shows what was last saved.
- Events, Crew and Money are the MVP tab screens with the selector above their title.
- Your profile and Your groups open from the Settings tab. One profile and one set of pay links cover every group. Tapping a group in Your groups switches to that group's Settings tab.
- The bell is one list for everything. Each row starts with the group's name, or "One-off", and tapping a row switches you there.
- Start or join another group opens only from the bottom of the selector. You land in the new group.
- An invite link opened by someone already signed in adds the group and keeps the others.

- [x] **Muting a one-off.**

    Decided Dec 2: yes. A one-off gets its own Settings tab, and the switch is there: [One-off, Settings tab](https://claude.ai/artifact/PcCUUX7VV5AyqSTn5pH5Vr#artboard-V2OneOffSettings).
- [x] **Your groups on their own screen.**

    Decided Dec 2: the profile has one "Your groups" row that opens the list. One extra tap to a group's settings is fine.

The invite link and QR are already MVP screens. v2 only changes what they open when you are in a group already.

## 2. One-off events and guests

Eight screens, two of them web pages. This is the set people outside your group see, so the guest pages matter as much as the app.

| Screen | Start from | For v2 | Status |
| --- | --- | --- | --- |
| Create event, who it's for | MVP Create event | One new choice at the start: this group, this group plus guests, or just a guest list | Final |
| Guests and the invite link | MVP Guest list, Invite sheet | The host adds guests by sharing a link through the phone's share sheet. Guests are marked apart from members | Final |
| Guest RSVP page (web) | MVP web invite page | The event, then a name and Going, Maybe or Can't. No account and no download. Drawn at phone and desktop width | Final |
| Guest event page (web) | New | What a guest sees after answering: the details, who's coming, the bring list and their share of the cost. Nothing else from the group | Final |
| Event page with guests | MVP Event detail | Guests in Who's coming, and what the host can do with them | Final |
| Inside a one-off | MVP Event detail, Guest list, Money tab | Picking a one-off in the selector switches you into it. Four tabs: Event, Guests, Money and Settings. There is no separate list of all one-offs | Final |
| A guest gets the app | New | Signing up from the guest page lands on that event, with the answer already in | Final |
| Make it a round | New | After the event: turn the guest list into a group, or the event into a yearly tradition | Final |

Approved Dec 2, making a one-off: [New event, who it's for](https://claude.ai/artifact/PcCUUX7VV5AyqSTn5pH5Vr#artboard-V2CreateWho), [the choices](https://claude.ai/artifact/PcCUUX7VV5AyqSTn5pH5Vr#artboard-V2CreateWhoSheet), [a one-off picked](https://claude.ai/artifact/PcCUUX7VV5AyqSTn5pH5Vr#artboard-V2CreateOneOff).

Approved Dec 2. The guest's two web pages were redrawn and approved on Dec 6, further down, so the web boards listed here are earlier drafts:

- **Guests and the invite link:** [One-off, Guests tab, host](https://claude.ai/artifact/PcCUUX7VV5AyqSTn5pH5Vr#artboard-V2OneOffHostGuests)
- **The guest's web pages:** [RSVP page](https://claude.ai/artifact/PcCUUX7VV5AyqSTn5pH5Vr#artboard-V2WebRsvp), [the same on a computer](https://claude.ai/artifact/PcCUUX7VV5AyqSTn5pH5Vr#artboard-V2WebRsvpWide), [event page after answering](https://claude.ai/artifact/PcCUUX7VV5AyqSTn5pH5Vr#artboard-V2WebEvent)
- **A guest gets the app:** [You're in](https://claude.ai/artifact/PcCUUX7VV5AyqSTn5pH5Vr#artboard-V2GuestApp)
- **Event page with guests:** [Group event with guests](https://claude.ai/artifact/PcCUUX7VV5AyqSTn5pH5Vr#artboard-V2EventGuests), [Guest list, members and guests](https://claude.ai/artifact/PcCUUX7VV5AyqSTn5pH5Vr#artboard-V2GuestList)
- **Make it a round:** [One-off that's over](https://claude.ai/artifact/PcCUUX7VV5AyqSTn5pH5Vr#artboard-V2OneOffOver), [the two choices](https://claude.ai/artifact/PcCUUX7VV5AyqSTn5pH5Vr#artboard-V2RoundSheet), [new group](https://claude.ai/artifact/PcCUUX7VV5AyqSTn5pH5Vr#artboard-V2RoundGroup)

Four calls made on Dec 2 before drawing:

- **No chat on the web.** Chat stays in the app, and the guest page says so.
- **A one-off that's over stays** in the selector, marked Over, until you leave it from its Settings tab.
- **Anyone with the link can answer.** The host can remove a guest and make a new link.
- **Guests see who's coming after they answer.** Before that they see a count.

The web pages also have a working laptop version to react to: [Rounds Guest Page](https://claude.ai/artifact/R54YBw5uYvPg6QoDvejn5r). It is not approved either.

**Dec 6: the website preview is the basis for the web pages.** The [Rounds Website](https://claude.ai/artifact/1vjE7B96xCRtT2puZsZQU4) has a home page, Create an event, the host's page, the guest invite and Your events, working in the browser. Its guest invite follows the calls above: names show only after answering, and there is no chat on the web. The two boards drawn on Dec 2 and the Rounds Guest Page are earlier drafts. The guest pages stay Drawn until you approve the preview's guest invite. Sprint 18 in the Sprint Plan builds from it.

**Dec 6, later: the guest's web pages are redrawn as set 2's own boards,** from the preview: [RSVP page](https://claude.ai/artifact/PcCUUX7VV5AyqSTn5pH5Vr#artboard-V2GuestWebRsvp), [the same on a computer](https://claude.ai/artifact/PcCUUX7VV5AyqSTn5pH5Vr#artboard-V2GuestWebRsvpWide), [event page after answering](https://claude.ai/artifact/PcCUUX7VV5AyqSTn5pH5Vr#artboard-V2GuestWebEvent), [the same on a computer](https://claude.ai/artifact/PcCUUX7VV5AyqSTn5pH5Vr#artboard-V2GuestWebEventWide). They are the preview's guest invite as a real guest gets it: no sample banner, no preview footer, and Get Rounds for iPhone in place of the "on its way" line. A guest's share of the cost is set 5's approved board. The three Dec 2 boards stay on the canvas as earlier drafts. Both web pages were approved on Dec 6.

**Dec 6: the confirm for removing a guest is drawn,** as a first draft: [One-off, removing a guest](https://claude.ai/artifact/PcCUUX7VV5AyqSTn5pH5Vr#artboard-V2GuestRemove). It is the same sheet as removing a member from a group. It says the invite link still works, so the guest could answer again until the host makes a new link. The guest isn't told they were removed.

**Build notes for the rest of set 2** (approved Dec 2, web pages not included)

- A one-off shows in the selector by name. Picking it switches into it, with four tabs: Event, Guests, Money and Settings.
- The host's Guests tab has the invite link on top, with Copy and Share. Share opens the phone's own share sheet. Anyone with the link can answer. The host can remove a guest and make a new link.
- A guest who gets the app lands on "You're in", with the answer they gave on the web already saved, then inside the one-off.
- A group event with guests says "The Usuals + guests" under the host. Its guest list keeps members and guests apart. Guests see that event and nothing else from the group.
- A one-off that's over stays in the selector, marked Over, until you leave it from its Settings tab.
- The host of a finished one-off gets Make it a round in place of Do it again. It offers a new group with the people who came, or a yearly tradition. A new group adds friends who have the app and sends the others the group's invite link.

The confirm for removing a guest was drawn and approved on Dec 6, so nothing in this set is left to draw. The tradition half of Make it a round opens set 3's Make it a tradition sheet.

- [x] **Repeats and Secret Santa on a one-off.**

    Decided Dec 2: both stay on the form.

**Build notes for "Create event, who it's for"** (approved Dec 2)

- "Who's it for" is the first field on New event. It starts on the group you're in.
- Tapping it opens a sheet with three choices: the group, the group plus guests, or just a guest list.
- Just a guest list makes a one-off with no group. The main button reads "Create and share the link" and opens the phone's own share sheet.
- For the group, or the group plus guests, the button stays "Send to" and the group's name.
- Repeats, Bring list and Secret Santa stay on the form for all three choices.

## 3. Traditions

Five screens. This is the "it remembers" set: an event that comes back every year carries last year with it.

| Screen | Start from | For v2 | Status |
| --- | --- | --- | --- |
| Make it a tradition | Parked "Save as a tradition" | On a past event, or when creating one: this happens every year | Final |
| Tradition page | New | Every year of one tradition: who hosted, who came, what was brought | Final |
| This year's draft | MVP Create event | The create form filled in from last year, with the next host suggested. The host confirms or changes it | Final |
| Traditions in the group | MVP Events tab | Where a group's traditions are listed, and what shows when the next one is due | Final |
| Secret Santa, no repeats | MVP Secret Santa host setup | Last year's pairs can't draw each other again, shown to the host as a rule and not as names | Final |

All of set 3 was approved on Dec 6. On the canvas, under "3 · Traditions":

- **Make it a tradition:** [Past event, with Make it a tradition](https://claude.ai/artifact/PcCUUX7VV5AyqSTn5pH5Vr#artboard-V2TraditionPast), [the sheet](https://claude.ai/artifact/PcCUUX7VV5AyqSTn5pH5Vr#artboard-V2TraditionSheet)
- **Tradition page:** [Friendsgiving](https://claude.ai/artifact/PcCUUX7VV5AyqSTn5pH5Vr#artboard-V2Tradition)
- **Traditions in the group:** [Events tab, Traditions](https://claude.ai/artifact/PcCUUX7VV5AyqSTn5pH5Vr#artboard-V2TraditionsTab), [Home, a tradition is due](https://claude.ai/artifact/PcCUUX7VV5AyqSTn5pH5Vr#artboard-V2TraditionDue)
- **This year's draft:** [the filled-in form](https://claude.ai/artifact/PcCUUX7VV5AyqSTn5pH5Vr#artboard-V2TraditionDraft)
- **Secret Santa, no repeats:** [host setup](https://claude.ai/artifact/PcCUUX7VV5AyqSTn5pH5Vr#artboard-V2SantaNoRepeats)

What the boards show, approved Dec 6. The last one is still open:

- [x] **A tradition is yearly.** An event set to repeat every year becomes one, and any past event can be made one.
- [x] **The Events switch gets a third choice,** Traditions, beside Upcoming and Past.
- [x] **The draft appears four weeks ahead,** as a card on Home for the person whose turn it is to host.
- [ ] **Who gets the card when there's no clear next host?** With a rotation (set 4, approved Dec 6) it goes to whoever's turn it is to host. With no rotation I've assumed last year's host. Say if that should differ.

## 4. Rotation and fairness

Four screens. "Whose round is it?" for a repeating event: the host rotates, and each host picks what that night is.

| Screen | Start from | For v2 | Status |
| --- | --- | --- | --- |
| Whose round is it | New | On a repeating event where hosts take turns. Home says whose round it is, and offers Plan it when it's yours | Final |
| Set up a rotation | New | A switch on a repeating event, Hosts take turns, with the order and who sits out | Final |
| Rotation history | New | The repeating event's page: who hosts next, with Skip and Swap, then each past night and who hosted it | Final |
| This round's draft | MVP Create event | The form with last time's day and time. The host names this round's night and sets the place | Final |

All of set 4 was approved on Dec 6, after a redraw from your direction. On the canvas, under "4 · Rotation: whose round to host":

- **Whose round is it:** [Home](https://claude.ai/artifact/PcCUUX7VV5AyqSTn5pH5Vr#artboard-V2RoundHome), [Home, your round to host](https://claude.ai/artifact/PcCUUX7VV5AyqSTn5pH5Vr#artboard-V2RoundYours)
- **This round's draft:** [December's night](https://claude.ai/artifact/PcCUUX7VV5AyqSTn5pH5Vr#artboard-V2RoundCreate)
- **Set up a rotation:** [Hosts take turns](https://claude.ai/artifact/PcCUUX7VV5AyqSTn5pH5Vr#artboard-V2RotationSetup)
- **Rotation history:** the repeating event's page, [as the owner](https://claude.ai/artifact/PcCUUX7VV5AyqSTn5pH5Vr#artboard-V2RotationHistory) and [as anyone else](https://claude.ai/artifact/PcCUUX7VV5AyqSTn5pH5Vr#artboard-V2RotationHistoryMember)

What the boards assume, for you to confirm or change:

- [x] **A rotation is who hosts a repeating event.**

    Decided Dec 6: one month can be game night and the next bonfire night. Only the host rotates. There is no driving or paying rotation, so the two Roles boards from the first draft are gone.
- [x] **The event's page shows only who is next.**

    Decided Dec 6, from your comment on the board: not everyone in the order.
- [x] **Who can skip or swap a turn.**

    Decided Dec 6: only the group's owner and the person whose turn it is. Everyone else sees no Skip or Swap.
- [x] **Who can change the order.**

    Decided Dec 6: only the group's owner. Edit shows for the owner alone.
- [x] **Anyone making a repeating event can turn Hosts take turns on,** and the order starts as everyone in the group.
- [x] **Whoever's round it is names the night and sets the place,** from a card on Home that opens the draft.
- [x] **The card shows as soon as the last night is over.**
- [x] **After someone hosts, they go to the bottom** of the order.
- [x] **Someone can sit out** of the order without leaving the group.

## 5. Money in the event

Four screens. The MVP has the Money tab; v2 moves money into the event itself. Rounds still never moves the money.

| Screen | Start from | For v2 | Status |
| --- | --- | --- | --- |
| Cost per head | MVP Create event, Event detail | The host's estimate on the form, shown to everyone before they answer | Final |
| Split it after | MVP Add expense | When the event ends, the host is offered a split among the people who came | Final |
| Pay from the event | MVP Settle up | Your share on the event page, with the pay links one tap away | Final |
| A guest's share | Set 2, Guest event page | The same share on the guest's web page, with the host's pay links | Final |

All of set 5 was approved on Dec 6. On the canvas, under "5 · Money in the event":

- **Cost per head:** [New event, cost per person](https://claude.ai/artifact/PcCUUX7VV5AyqSTn5pH5Vr#artboard-V2CostCreate), [the event page before you answer](https://claude.ai/artifact/PcCUUX7VV5AyqSTn5pH5Vr#artboard-V2CostEvent)
- **Split it after:** [the offer on the host's Home](https://claude.ai/artifact/PcCUUX7VV5AyqSTn5pH5Vr#artboard-V2CostOffer), [the split](https://claude.ai/artifact/PcCUUX7VV5AyqSTn5pH5Vr#artboard-V2CostSplit)
- **Pay from the event:** [your share, with the pay links](https://claude.ai/artifact/PcCUUX7VV5AyqSTn5pH5Vr#artboard-V2CostPay)
- **A guest's share:** [on the website's guest invite page](https://claude.ai/artifact/PcCUUX7VV5AyqSTn5pH5Vr#artboard-V2CostGuestWeb)

What the boards show, approved Dec 6:

- [x] **The estimate is one optional row on the form,** "Cost per person", under Repeats. On the event it sits beside the host's name, so it is seen before answering.
- [x] **The split is offered the day after,** as a card on the host's Home, with Split it and Not this time.
- [x] **The split is even, among the people who came.** The host can tap someone to leave them out.
- [x] **Your share opens from the Costs row** on the event, as a sheet with Venmo, Cash App, Zelle and Mark as paid.
- [x] **A guest's share is a card on the website's guest invite page,** under the bring list, with the host's pay links.
- [x] **Only the host can mark a guest's share paid.**

    Decided Dec 6, in the Sprint Plan.

## 6. Nudges

Four screens. The app does the awkward asking: unpaid balances, missing RSVPs and unclaimed things on the bring list. The MVP already nudges for RSVPs and lets you nudge one person about money.

| Screen | Start from | For v2 | Status |
| --- | --- | --- | --- |
| Who hasn't | MVP Guest list, Owed to you | One host view of who hasn't answered, paid or claimed, with one Nudge for all of them | Final |
| What a nudge says | MVP Push examples | The words of each push, polite and never naming an amount on the lock screen | Final |
| Automatic nudges | MVP Create event | The host chooses what Rounds asks about by itself, and how often at most | Final |
| Turning nudges down | MVP Settings, Mute a group | How the person on the receiving end quiets them, per group | Final |

All of set 6 was approved on Dec 6. On the canvas, under "6 · Nudges":

- **Who hasn't:** [the way in, on the host's event page](https://claude.ai/artifact/PcCUUX7VV5AyqSTn5pH5Vr#artboard-V2NudgeEvent), [the one view](https://claude.ai/artifact/PcCUUX7VV5AyqSTn5pH5Vr#artboard-V2NudgeWho), [after a nudge](https://claude.ai/artifact/PcCUUX7VV5AyqSTn5pH5Vr#artboard-V2NudgeSent)
- **What a nudge says:** [five pushes on the lock screen](https://claude.ai/artifact/PcCUUX7VV5AyqSTn5pH5Vr#artboard-V2NudgePush)
- **Automatic nudges:** [the host's choices](https://claude.ai/artifact/PcCUUX7VV5AyqSTn5pH5Vr#artboard-V2NudgeAuto)
- **Turning nudges down:** [the group's Settings tab](https://claude.ai/artifact/PcCUUX7VV5AyqSTn5pH5Vr#artboard-V2NudgeDown)

What the boards show, approved Dec 6:

- [x] **The way in is on the host's event page,** a "Waiting on 4" button in Who's coming. Only the host sees it.
- [x] **One view, three lists:** no answer yet, haven't paid, and bringing nothing yet, as two-per-row tiles. One Nudge covers all of them, and someone on two lists gets one push.
- [x] **A second tap inside 24 hours sends nothing.** The button reads Nudged today and says it comes back tomorrow.
- [x] **Automatic nudges are set from that same view,** not from New event. The host picks answers, payments and the bring list, and once a day, every 2 days or once a week at most.
- [x] **Rounds asks three times at most for each thing.** Answers and the bring list stop when the event starts. Added to the Sprint Plan on Dec 6.
- [x] **A push names the event and never an amount.** An automatic nudge names no one, because nobody pressed anything.
- [x] **Turning nudges down is one switch in the group's Settings tab,** under Mute this group. The host is not told who turned them down.
- [x] **Automatic nudges are off until the host turns them on for an event.**

    Decided Dec 6, in the Sprint Plan.

## 7. Birthday autopilot

Five screens. Everything here is hidden from the birthday person until the day.

| Screen | Start from | For v2 | Status |
| --- | --- | --- | --- |
| Birthday heads-up | MVP Home birthday row | A card and a push for everyone but the birthday person, a couple of weeks ahead | Final |
| Wishlist | MVP Your profile, Secret Santa wish list | Link tiles on your profile. Friends claim one, and you never see who claimed what | Final |
| Gift chip-in | Parked gift pool and chip-in | One gift, a target and who's in. Paid through the organiser's pay links | Final |
| Group card | New | Everyone signs one card, and the birthday person opens it on the day | Final |
| Birthday plan | Parked Birthday template | One page per birthday that holds the three above | Final |

All of set 7 was approved on Dec 6. On the canvas, under "7 · Birthday autopilot":

- **Birthday heads-up:** [the card on Home](https://claude.ai/artifact/PcCUUX7VV5AyqSTn5pH5Vr#artboard-V2BdayHome), [the two pushes](https://claude.ai/artifact/PcCUUX7VV5AyqSTn5pH5Vr#artboard-V2BdayPush)
- **Wishlist:** [on your own profile](https://claude.ai/artifact/PcCUUX7VV5AyqSTn5pH5Vr#artboard-V2BdayWishMine), [what friends see](https://claude.ai/artifact/PcCUUX7VV5AyqSTn5pH5Vr#artboard-V2BdayWish)
- **Gift chip-in:** [starting one](https://claude.ai/artifact/PcCUUX7VV5AyqSTn5pH5Vr#artboard-V2BdayChipInNew), [the chip-in](https://claude.ai/artifact/PcCUUX7VV5AyqSTn5pH5Vr#artboard-V2BdayChipIn), [chipping in](https://claude.ai/artifact/PcCUUX7VV5AyqSTn5pH5Vr#artboard-V2BdayChipInPay)
- **Group card:** [signing it](https://claude.ai/artifact/PcCUUX7VV5AyqSTn5pH5Vr#artboard-V2BdayCard), [opened on the day](https://claude.ai/artifact/PcCUUX7VV5AyqSTn5pH5Vr#artboard-V2BdayCardOpen)
- **Birthday plan:** [the one page](https://claude.ai/artifact/PcCUUX7VV5AyqSTn5pH5Vr#artboard-V2BdayPlan)

What the boards show, approved Dec 6:

- [x] **The plan makes itself.** Two weeks ahead Rounds opens a plan for the birthday, shows the card on Home and sends the push. Nobody has to start it.
- [x] **The birthday person gets the card and nothing else.** On the day they get a push and open the card. They never see the plan page, the chip-in or the claims.
- [x] **A claimed wish reads Taken, with no name on it,** to friends too. Your own claim reads "You're getting this", with Undo.
- [x] **A friend's wishlist opens from the birthday plan.** It is not on their member profile the rest of the year.
- [x] **Whoever starts the chip-in is the organiser,** and there is one chip-in per birthday. Each person chooses their own amount.
- [x] **Chipping in works like paying a share:** the organiser's pay links, then Mark as paid. The total counts what is marked paid.
- [x] **One message each on the card,** and signers can read the others before the day. Redrawn Dec 6 from your comment: the opened card is a full screen with confetti, a big greeting and each message as a tinted note at a slight tilt, and the signing screen shows the same notes. The tilt, the confetti and a display text style were added to the design system on Dec 6. Motion 27, at the end of set 7's row on the canvas, shows the birthday person opening the app and then the card (added Dec 6 from your comment). It assumes their Home shows a card from the group on the day. Motion 27 stays a draft until the v2 motion pass.
- [x] **One plan per person per group.** Someone in two groups gets a plan, a card and a chip-in from each. Approved with the set on Dec 6.

## 8. Supporting tools

Two screens. The roadmap lists four tools here, and two of them, availability polls and the bring list, are already in the MVP.

| Screen | Start from | For v2 | Status |
| --- | --- | --- | --- |
| Carpools | MVP Bring list | Offer a ride with seats, and see who's riding with whom | Final |
| Circles | MVP Crew tab, Create event | A smaller set of people inside a group, and inviting just them to an event | Final |

All of set 8 was approved on Dec 6. Circles stay in v2: you see a use for them. On the canvas, under "8 · Supporting tools: carpools and circles":

- **Carpools:** [the Rides row on the event](https://claude.ai/artifact/PcCUUX7VV5AyqSTn5pH5Vr#artboard-V2RideEvent), [who's riding with whom](https://claude.ai/artifact/PcCUUX7VV5AyqSTn5pH5Vr#artboard-V2Rides), [offering a ride](https://claude.ai/artifact/PcCUUX7VV5AyqSTn5pH5Vr#artboard-V2RideOffer)
- **Circles:** [on the Crew tab](https://claude.ai/artifact/PcCUUX7VV5AyqSTn5pH5Vr#artboard-V2CircleCrew), [one circle](https://claude.ai/artifact/PcCUUX7VV5AyqSTn5pH5Vr#artboard-V2Circle), [making one](https://claude.ai/artifact/PcCUUX7VV5AyqSTn5pH5Vr#artboard-V2CircleNew), [Who's it for, with circles](https://claude.ai/artifact/PcCUUX7VV5AyqSTn5pH5Vr#artboard-V2CircleWho), [New event for a circle](https://claude.ai/artifact/PcCUUX7VV5AyqSTn5pH5Vr#artboard-V2CircleCreate)

What the boards show, approved Dec 6:

- [x] **Rides are a row on every event,** beside Chat and Costs. There is no switch for them on New event.
- [x] **A ride is seats and one note.** The driver sets how many seats and can say where and when they leave. No maps or routes.
- [x] **Taking a seat is one tap.** Your tile then reads You, with a way to give the seat up. That state isn't drawn.
- [x] **Circles live on the Crew tab,** above Members, as two-per-row tiles. A circle's mark is round where a group's is square.
- [x] **Anyone in a group can make a circle, and only the people in it can see it.** The rest of the group isn't told.
- [x] **Whoever started a circle edits it:** its name and who's in.
- [x] **An event for a circle is hidden from the rest of the group.** Decided Dec 6.

## After the screens

The same three passes as the MVP, once the light screens are Final.

1. **Dark.** Every v2 screen checked in the approved dark colors. The 71 dark boards were made on Dec 6, on the canvas's V2 · Dark page, and wait on your approval.
2. **Motion.** Done. Motion 18 and Motions 27 to 34 were approved on Dec 6.
3. **Build notes and sprints.** Short build notes per set, the v2 tables added to the spec, then a v2 sprint plan.

## Your calls

These are open in the roadmap or came up while listing the screens. None of them blocks set 1.

- [ ] **The headline.** The roadmap asks which v2 feature leads: traditions or money. It decides which set gets drawn with the most care, and which goes on the store page.
- [ ] **Guests and chat.** Set 2 has the question.
- [ ] **Order.** The sets follow the roadmap's order. Say so if a later one should jump ahead.
