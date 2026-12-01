# Sprint 7 · Find a date

Dates: Dec 1 to. Status: in progress.

Branch `sprint-7/find-a-date`, cut from `main` at 1fd93da (Sprint 6 merged, PR 11).

## What was built

Built by three builders in parallel worktrees against a contract set first (Caleb, Nov 30), then merged here.

- **The New event sheet** (`MvpNew`, `lib/features/poll_form/new_event_sheet.dart`). The "+" on Home and the Events tab opens it. Set a date opens Create event, as before; Poll the group opens Start a poll. Home's Start and Events' Start an event still open Create event directly.
- **Start a poll** (`MvpPollNew`, `MvpPollNewEmpty`, `lib/features/poll_form/`):
  - It rises over the tab with no tab bar.
  - The fields are the event name, then Days to offer as a strip of date tiles, each with a remove badge.
  - The Add tile opens the phone's date picker from today on, and leaves at the most days.
  - The time is "The same for every day." and can be cleared. Where and Note to guests are Create event's.
  - Send poll to <group> stays off until there is a name and enough days, from `app_config`'s limits. The help line reads "Add a name and at least 2 days. You can offer up to 5."
  - On send it lands on the new poll's page. It has Create event's discard sheet, skeleton, error and problem toasts.
- **The poll on the event page** (`MvpPoll`, `MvpPollHost`, `lib/features/poll/`, `lib/features/event/`). One event page shows the poll, then the event:
  - "Picking a day" chip, "Day not set yet · 7 PM" on this phone's clock, place and Directions, the host line.
  - **Voting:** "Which days work for you?", one row per day with "N of M can" and Can / Can't (Motion 5). Each tap shows at once and saves behind it.
  - **The host:** "Pick the day" with the days ranked and Pick on each day still to come. Then a row for each friend who hasn't answered ("Asked 2 days ago", a poll Nudge). Then the host's own vote rows, then "See everyone's answers". More has Cancel only.
  - **A cancelled poll** shows the banner and the struck title, with no choices.
- **Confirm the day** (`MvpPollPick`): "Set it for Saturday, Dec 5?", who becomes Going and who is asked, Set the date / Not yet.
- **Motion 22 and Date set** (`MvpPollSet`):
  - On the host's phone the page turns into the event in place: the chip folds away, the day line takes the day, then Who's coming and the RSVP rise in.
  - The toast reads "Date set. 6 friends are marked Going."
  - A friend's phone, and Reduce Motion, get the fast crossfade.
- **Everyone's answers** (`MvpPollGrid`, `MvpPollGridFive`, `lib/features/poll_answers/`):
  - It is pushed on Home or Events.
  - It reads "7 of 8 have answered. Saturday is ahead." and "All 7 PM".
  - People run down the side and days across the top, with Can, Can't or "–" in each cell, a "Can make it" total, and the best day tinted.
  - Five days and seven names fit the 320-point phone at the largest text with no sideways scrolling.
- **Poll cards** (`MvpEvents`' Game night, Motion 22's card note) on the Events tab and Home's Coming up:
  - A "?" tile under the first day's month, "Picking a day · N to choose from", and a Vote chip until you've voted.
  - After the pick the card fades into the event's card.
- **The bell's poll rows** (`MvpInbox`): a new poll, a nudge to vote and the day picked. A Vote button sits on a new poll or a nudge while you haven't voted.

## What was left out, and why

- **The entry's "Not yet":** the grey line in chat saying a date was picked (Sprint 9).
- **Where a board draws a later sprint's part, also left out:** `MvpPollSet`'s Chat row ("No messages yet"), Sprint 9.

## Schema changes

**`20261201025648_create_date_polls.sql`** (191 new database tests; 1,836 in all, 45 files):

- **`events.status` gains `polling`.** A polling event has no `starts_at`, `starts_on` or `ends_at` and no repeat. A trigger refuses a direct write that changes one (RD018).
- **New tables, each with row-level security, policies and tests:**
  - `date_poll_options` (id, event_id, starts_at or starts_on): 2 to `poll_max_days` per poll, one per day, the max also checked by a trigger.
  - `date_poll_votes` (option_id, user_id, available, updated_at), unique on option and person.
  - Both are readable by the event's group's active members, written only through the functions below, and kept, read-only, after the pick.
- **`app_config`** gains `poll_min_days` (2). `poll_max_days` (5) was there since Sprint 0.
- **Functions the app calls:**
  - `create_poll(poll_event_id, poll_title, poll_days, poll_time, poll_time_zone, poll_place_name, poll_address, poll_note)`: the server joins each day and the time into a moment in the zone. The host is Can on every day.
  - `vote_on_poll(vote_option_id, vote_available)`;
  - `pick_poll_day(pick_event_id, pick_option_id)`: Can voters and the host become Going, everyone else has no answer. Picking the same day again changes nothing.
  - `send_nudge(…, 'poll')`, for a member with no vote.
- **Rewritten, same names:**
  - `update_event`, `lock_secret_santa` and `send_nudge` refuse a polling event (RD018);
  - `refuse_answer_after_cancel` refuses an RSVP to one too;
  - `tell_about_event` tells about polls;
  - `cancel_event` already works on a poll.
- **Pushes and the bell:**
  - `poll_new` tells every member but the host;
  - `poll_nudge` tells the nudged person;
  - `poll_picked` tells every member but the host the day.
  - A poll never also sends `event_new`, and a pick never `event_changed`. A cancelled poll tells those who voted (`event_cancelled`).
  - Their words are `pushPoll*` in the strings file, exported to `send-push`.
- **New errors:** RD018 `event_polling`, RD019 `poll_closed`, RD020 `day_passed`. The next free code is RD021.

`/rls-audit` (Dec 1) passes on all six checks, with three low notes:
- the three new trigger functions, like Sprint 6's, don't take execute back from `service_role` (no exposure);
- `service_role` can run the poll functions, which refuse it without a signed-in person (RD001);
- two existing tests changed with the new behaviour, without weakening a check (`crew_access_test.sql`'s list of owner-run functions, `send_nudge_test.sql`'s `poll` kind).

## Decisions made along the way

Approved by Caleb on Dec 1, before the build:

1. **The host's own votes.** The host starts as Can on every day they offer, and can change any of them until the pick, like everyone else (Caleb: "just in case, because life can come up"). `MvpPollGrid` draws the host as Can on every day. No board draws the host voting, so the host's page carries `MvpPoll`'s "Which days work for you?" rows under the Pick list.
2. **Where a poll sits before the pick:** at the top of Upcoming with its "Picking a day" chip, and in Home's Coming up. Up next stays the next event that has a date.
3. **The host's More menu on a poll** has Cancel only, as Sprint 5 built it. The days and the time can't be edited once the poll is sent.
4. **A poll whose days have all passed** stays open until the host picks or cancels. Pick shows only on days still to come.
5. **"Asked 2 days ago"** on the host's not-answered rows counts from when the poll was sent.

Made while building, each to keep or change:

6. **`create_poll` takes no group:** it uses the caller's one group (RD006 with none).
7. **A poll needs its zone.** A missing one is refused, where `create_event` falls back to UTC.
8. **"Past" is whole days in the event's zone,** for `create_poll` and the pick alike. Today can still be offered and picked after its time has gone by.
9. **Every vote counts as a reply when a poll is cancelled,** Can or Can't: everyone who voted is told.
10. **The "RSVP nudges" switch** (Sprint 11's Settings) covers poll nudges too.
11. **A poll cancelled before its pick is in no list.** It has no day, so it is neither upcoming nor past. It still opens from the bell, with the cancelled banner and no choices.
12. **Votes aren't live.** `date_poll_votes` isn't in Realtime's publication; a poll's page and Everyone's answers refresh on a pull down and when they show again.
13. **Only active members count:** a leaver's votes stay in the table, but the counts, the grid and the pick's Going leave them out.
14. **The event model holds a poll:** `Event.start` and `ends_at` are empty while it has no day, and `EventDetail.poll` carries the days and votes. One event page shows the poll and then the event, as Motion 22 draws it.
15. **Who becomes Going** is everyone who said Can on the picked day, plus the host, as the server marks them. The confirm sheet names one or two people asked to reply, and says "The rest" past that.
16. **Tied days** all get the mint tile and "most so far", but only the first still to come gets the plum Pick. A day already over keeps its vote rows, with the past tile.
17. **A failed vote** shows a toast with Retry. A vote refused because the day was picked or the poll cancelled reloads the page, with no toast.
18. **"When it shows again"** means coming back from a page above, switching tabs, or the app returning to the front, for the poll page and Everyone's answers alike.
19. **The poll card** follows `MvpEvents`: "Picking a day · N to choose from" is the details line, not a chip. Once you've voted (the host always has), it has no Vote chip.
20. **Polls lead This week** on the Events tab. Home's Coming up lists open polls first, then the events after Up next, two cards in all. With only polls ahead, Home shows them under Coming up with no Up next, rather than "No plans yet".
21. **The grid's order** is You, then the host, then those who voted, then those who didn't, each in join order, as `MvpPollGrid` draws Alex last. A day is named by its weekday, or by its date when two offered days share one.
22. **At the largest text** every name in the grid shrinks together, down to the default size, before any is cut to "…"; without it every name read "S…" at 3.1x.
23. **Start a poll's day tiles** always show the weekday with the month under it, as drawn. The shared `DateTile`'s rule of showing the month past a week doesn't apply.
24. **The Add tile's picker** opens on the day after the last one offered, or today. On iPhone the day showing when the wheel closes is added. A day offered twice is offered once.
25. **Start a poll waits on the limits:** a skeleton, then an error with Try again, so Send's rule and the help line always use the real numbers. A phone that can't name its zone can't send a poll, because the server needs one (decision 7).
26. **Icons with no size token** take the nearest: the sheet's 20-point icons `icon-sm`, the Add plus `icon-md`, the grid's tick and cross Sprint 6's 14 and 12 amounts. "See everyone's answers"' chevron is 18 where the board draws 16.
27. **The confirm sheet has a close button,** as every sheet does (Sprint 0), though the board draws none.
28. **The event page's day line ticks when it changes** on every event, as Motion 22 needs.
29. **The page skeleton is the event's shape,** since the app doesn't know it's a poll until it loads.


## Names added or changed

## Known bugs and rough edges

## Done-when checks

| Line | Checked by | Result |
| --- | --- | --- |
| A poll can't be sent with 1 day, and the server refuses a sixth. | | |
| Five days and seven names fit on the smallest phone with no sideways scrolling. | | |
| A phone set to Eastern votes on 9 PM for a poll made at 8 PM Central. | | |
| After Pick, friends who said they can are Going, the rest are asked, and everyone gets the push. | | |
| A vote can be changed until the pick, and not after. | | |
| Only the host sees Pick and Nudge. | | |

## Where the next sprint picks up
