# The tour's pick

The record of which features get a stop in the tour ("Take the tour"), and why. Replaced whole each time the pick is run: by a piece that adds, changes or removes a stop, and again at every release prep. The rules are the Onboarding tutorial deep dive's "The pick" (steps 1 to 7), as `docs/sprints/tour-1-plan.md` carries them; the list itself is `lib/features/tour/tour_stops.dart`.

- **Run on:** Dec 23, 2026, at 1.6.0's release prep, on branch `release/1.6.0-prep`, cut from `dev` at `25c8c4f`. The run before was Dec 17, for tour piece 1.
- **The result:** the same nine stops, with the same words. What was built since Dec 17 (Birthday pieces 1 to 3, Sprint 18 and Chat piece 7) adds two candidates that pass the gates, and both mark under 6.
- **Aimed at:** 1.6.0.
- **Cap:** nine stops for any one person (Caleb, Dec 16). A candidate under 6 of 10 gets no stop.

## Step 1 · Where things stand

- Merged into `dev`: every Chat piece (1 to 7), Money in the event (money-1), Nudges (nudges-1), notify-1, What's new (whats-new-1), Sprint 18, the tour (tour-1), Birthday pieces 1 to 3 and the fixes up to PR 142.
- Approved and not yet built: nothing. Rounds+ for 2.0, `money-2` and Notifications pieces 2 to 4 have no approved plan, so no picked control is in motion.
- Since the last run Home shows a birthday plan's card above Coming up, which can push the Reply stop's plan lower; the tour scrolls it into view.

## Step 2 and 3 · The candidates, and the gates

Every row is a thing a person can do. The gates: Built, Ships with the tour, Not in motion, Can be pointed at (one control on a tab's first screen, the top bar or the tab bar), Not already taught, For everyone, Not setup.

| Candidate | Where | Out at the gate |
| --- | --- | --- |
| Your profile, Settings, your groups, pay links, the calendar feed | Behind the profile circle | Not setup |
| Get started (Invite friends, Start an event) | Home, a new group | Not already taught: they are the two steps |
| Invite | Crew's group card | Not already taught: Get started's first step, and Crew's empty state for a group of one |
| Reactions, swipe to reply | Inside a chat | Can be pointed at (inside a pushed screen; tour-2's tips at the point of use) |
| Date polls (vote) | Inside a poll's page | Can be pointed at |
| Event chat, the bring list, Secret Santa | Inside an event | Can be pointed at |
| Waiting on, Nudge | Inside an event, the host's | Can be pointed at, and For everyone (the host's) |
| Group settings, the Nudges switch | Crew, the owner's | For everyone |
| Your wishlist, Birthday cards, Answered an invite on the web? | Your profile | Can be pointed at (behind the profile circle) |
| A friend's wishlist, the gift chip-in, signing the card itself | Inside a birthday plan | Can be pointed at (inside a pushed screen) |
| Headcounts and polls in the crew chat, plans from a message | Inside a chat | Can be pointed at |
| What's new, Take the tour | Settings | Not setup |

Every other candidate passes every gate and is marked below.

## Step 4 · The marks

Core, Hidden, Soon, Theirs, Only Rounds; 0 to 2 each, out of 10.

| Candidate | Where | C | H | S | T | O | Total | In? |
| --- | --- | --- | --- | --- | --- | --- | --- | --- |
| Reply (answer in the card) | Home | 2 | 2 | 2 | 2 | 2 | 10 | In, when a plan waits on you |
| New event | Top bar | 2 | 2 | 2 | 2 | 1 | 9 | In |
| Crew chat | Crew | 2 | 1 | 2 | 2 | 2 | 9 | In, when the group has someone besides you |
| Circles | Crew | 1 | 2 | 1 | 2 | 2 | 8 | In, when the group has someone besides you |
| Group selector | Top bar | 1 | 2 | 1 | 2 | 1 | 7 | In |
| Events tab (with past events) | Tab bar | 2 | 0 | 2 | 2 | 1 | 7 | In |
| Balances on Home | Home | 2 | 1 | 1 | 1 | 2 | 7 | Out: the one overrule (below) |
| Bell | Top bar | 1 | 1 | 2 | 2 | 0 | 6 | In |
| Crew tab | Tab bar | 1 | 0 | 2 | 2 | 1 | 6 | In |
| Money tab | Tab bar | 2 | 0 | 1 | 1 | 2 | 6 | In |
| Birthday row on Home | Home | 1 | 1 | 0 | 1 | 2 | 5 | Out: under 6 (only near a birthday) |
| Birthdays on Crew, with Sign the card while a plan is open | Crew | 1 | 1 | 0 | 1 | 2 | 5 | Out: under 6 |
| A friend's birthday plan (its card) | Home | 1 | 0 | 0 | 1 | 2 | 4 | Out: under 6. It shows only in the two weeks before a birthday, says what it is on its own button, and comes with a push |

## Step 5 · The choice

One list serves both audiences: each stop's `showsWhen` decides on the phone, so a starter and a joiner get different tours from it.

- No two stops on one control. Home's content has one stop (Reply) and Crew's two (Crew chat, Circles); the top bar and the tab bar are the app's frame and don't count toward a tab's three.
- Stops outside Home: Events, Crew, Crew chat, Circles, Money.
- **The one overrule:** the Money tab takes the slot Balances on Home would have. They teach the same thing; Balances shows only once a cost exists, while the Money tab is always there for both audiences.

**Next two that just missed:** Balances on Home (7, overruled) and the birthday row on Home (5; it ties with Birthdays on Crew and goes first by tab order).

## Step 6 · The stops and their words

In the order the eye travels: the top bar, Home's content, then the tabs left to right. The words are the boards', approved Dec 16, checked again on Dec 23, and match `dev`'s names (the bell's screen is "Notifications", the selector's menu "Switch group", the choices "Going", "Maybe" and "Can’t").

| # | Stop | Anchor | Tab | Shows when | Title | Line |
| --- | --- | --- | --- | --- | --- | --- |
| 1 | Group selector | `groupSelector`, the pill on Home's top bar | Home | always | Switch group | Move between your groups and one-offs, or start or join another group. |
| 2 | Bell | `bell`, on Home's top bar | Home | always | Notifications | New invites, replies and reminders from all your groups land here. |
| 3 | New event | `newEvent`, on Home's top bar | Home | always | New event | Plan something for the whole group, or just a few of you, from here. |
| 4 | Reply | `homeReply`, the three choices on the first plan on Home still waiting on you: Up next, or else the first under Coming up | Home | a plan waits on your answer | Reply | Say Going, Maybe or Can’t right here, without opening the plan. |
| 5 | Events tab | `tabEvents` | Events | always | Events | Every plan in the group, and the ones that already happened. |
| 6 | Crew tab | `tabCrew` | Crew | always | Crew | Everyone in the group, their birthdays, and the crew chat. |
| 7 | Crew chat | `crewChat`, the card under the group card | Crew | the group has someone besides you | Crew chat | Talk with the whole group, not just about one plan. |
| 8 | Circles | `crewCircles`, the Circles section: its heading, tiles and New circle | Crew | the group has someone besides you | Circles | Smaller groups inside the crew. Only the people in a circle see it and its plans. |
| 9 | Money tab | `tabMoney`, the last stop, with Done | Money | always | Money | See who owes who across every plan, and settle up. |

**Who sees what:**

- **Someone who started a group, alone in it:** six stops, 1, 2, 3, 5, 6 and 9. The Crew tab leaves out the crew chat and Circles for a group of one (`crew_list.dart`), and a new group has no plan to answer.
- **Someone who joined a group with a plan to answer:** all nine.
- **Someone who joined a group with no plans yet:** eight, all but Reply.

## Step 7 · Would change if

| Stop | Would change if |
| --- | --- |
| Group selector | the selector went back to showing only from a second group (`groupSelectorOf`), or left the top bar |
| Bell | the bell left Home's top bar, or the notifications pieces gave its list a tab of its own |
| New event | New event left the top bar, or Home's Get started became the only way to start one |
| Reply | Home stopped answering in the card (`HomeRsvpCard`), or Up next and Coming up were redrawn without the choices |
| Events tab | past events or date polls left the Events tab (the line names them), or the tabs were reordered |
| Crew tab | birthdays or the crew chat left the Crew tab (the line names both) |
| Crew chat | the crew chat's card left the Crew tab, or showed for a group of one |
| Circles | Circles left the Crew tab, or became the owner's alone |
| Money tab | Balances on Home grew into the place to settle up, so the overrule no longer holds, or Money left the tab bar |
