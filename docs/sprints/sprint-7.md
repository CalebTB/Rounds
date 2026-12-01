# Sprint 7 · Find a date

Dates: Dec 1. Status: finished in code, waiting on Caleb: the phone steps, and the push of the pick waits for Firebase (Sprint 6, decision 6).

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
30. **The poll's Nudge is the board's width at rest** (found on the simulator, Dec 1). Sprint 6's Nudge holds the width of "Nudged" at all times, which wrapped "Jordan hasn't answered" onto two lines at 1x. `NudgeButton` gains `keepsWidth` (default true, so the guest list and Secret Santa are unchanged). The poll's rows pass false: "Nudge" is as wide as `MvpPollHost` draws it, and the button grows to "Nudged" as it settles, over `durationFast`, at once with Reduce Motion on, its words never scaled. Once nudged, a long name may wrap.


## Names added or changed

- **Tables** (in `docs/names.json`): `date_poll_options`, `date_poll_votes`. `events.status` gains `polling`; `app_config` gains `poll_min_days`.
- **Server functions,** each in `docs/names.json` and awaiting Caleb's approval:
  - called by the app: `create_poll`, `vote_on_poll`, `pick_poll_day`;
  - triggers: `enforce_poll_max_days`, `refuse_change_while_polling`, `refuse_santa_while_polling`.
  - `refuse_answer_after_cancel` now also refuses an answer to a poll. Its name no longer says all it does; a rename is Caleb's call (`/change-name`).
- **Notification kinds:** `poll_new`, `poll_nudge`, `poll_picked`. `docs/names.json` now lists all ten kinds under `notification_kinds`; Sprint 6's seven weren't listed before.
- **Routes:** `/new-poll` (Start a poll) and `<tab>/answers/<id>` (Everyone's answers).
- **New shared pieces:**
  - `DateTile`'s `mostCan` tone (the mint tile);
  - `AppChoice`'s `small` look, for Can / Can't;
  - `AppIcons.poll`;
  - `showPlaceSheet`, Create event's Where sheet without its form;
  - `PollLimits` and `pollLimitsProvider`;
  - `PollsRepository`, `pollsRepositoryProvider`, `FakePollsRepository`.
- **Moved:** Sprint 6's tests that used `poll_new` as "a kind this build doesn't know" now use `chat_message`, with the same assertions.

## Known bugs and rough edges

- **No push of a poll has reached a phone.** Firebase, the Apple key and `send-push`'s deploy are still Caleb's (Sprint 6).
- **`send-push`'s tests (64 cases) have never run under Deno,** which isn't installed here; they pass under node through a shim.
- **Votes aren't live** (decision 12): a friend's vote shows on a pull down or when the page shows again.
- **The cancel sheet on a poll** reuses the event's words, "Everyone who was invited will be told", but only those who voted are told (decision 9). This joins Sprint 6's open question on the same sheet.
- **The bell's first waiting row gets the coral button** whatever its kind. `MvpInbox` draws Reply coral and Vote fill, with Reply first. Today they agree; a Vote row above a Reply would be coral (the design check's note).
- **The fake bell isn't joined to the fake events,** so a second phone's `poll_picked` row is proven only against the local stack.
- **Nothing in the database stops a poll from mixing timed and day-only days;** only `create_poll` keeps them one kind.
- **The audit's low notes:** the new trigger functions and the poll functions keep `service_role`'s execute (no exposure; Sprint 6 has the same note).
- **Not tested:** two people voting, picking or cancelling at the same moment (the locks are read, not stress-tested).

## Done-when checks

| Line | Checked by | Result |
| --- | --- | --- |
| A poll can't be sent with 1 day, and the server refuses a sixth. | `test/features/poll_form/start_poll_screen_test.dart` (Send poll stays off with 1 day, comes on with a name and 2, the Add tile goes at 5), `poll_form_test.dart`; `supabase/tests/create_poll_test.sql` (1 day and 6 refused, as each test person); `test/local_stack/date_poll_local_stack_test.dart` (1 day and 6 refused, 5 sent, through the app's real repository) | Passes. On a phone: not run (step 5) |
| Five days and seven names fit on the smallest phone with no sideways scrolling. | `test/features/poll_answers/answers_sizes_test.dart` (the 320-point phone, 5 days, 7 names, every text size; no sideways scroll, every mark reachable, no name cut to "S…") | Passes. On a phone: not run (step 4) |
| A phone set to Eastern votes on 9 PM for a poll made at 8 PM Central. | `test/features/poll/poll_done_when_test.dart` (Sam on Central reads 8 PM, Jordan on Eastern 9 PM, and his vote is the same moment), `poll_vote_test.dart`, `poll_words_test.dart`, `poll_answers/answers_screen_test.dart` | Passes. On a phone: not run (step 1) |
| After Pick, friends who said they can are Going, the rest are asked, and everyone gets the push. | `poll_done_when_test.dart` (on four phones), `poll_host_test.dart`; `supabase/tests/vote_and_pick_test.sql` (Going, no answer, the `poll_picked` rows for everyone but the host); `date_poll_local_stack_test.dart` (the same through the real repositories, and the bell's `poll_picked` row reading the day for each member but Sam); `test/features/inbox/inbox_poll_test.dart` (the bell's row, 8 PM on Eastern) | Going, asked and the bell's rows: pass. The push reaching a phone: **not run**, needs Firebase (step 3) |
| A vote can be changed until the pick, and not after. | `poll_done_when_test.dart` (Jordan changes his vote twice; after Sam's pick his old page is refused, reads the event and keeps his vote), `poll_vote_test.dart`; `vote_and_pick_test.sql`; `date_poll_local_stack_test.dart` (a vote changed, then refused with `pollClosed`) | Passes. On a phone: not run (step 2) |
| Only the host sees Pick and Nudge. | `poll_done_when_test.dart` (no Pick or Nudge on Casey's, Alex's or Jordan's phone; both on Sam's before the pick, neither after), `poll_vote_test.dart`, `poll_host_test.dart`; `vote_and_pick_test.sql` (only the host can pick or nudge); `date_poll_local_stack_test.dart` (a friend's pick and nudge refused) | Passes. On a phone: not run (step 2) |

### Steps on real phones

Run these with Sprint 7's migration on live. Step 3 also needs Firebase, the Apple key and `send-push` deployed (Sprint 6's B steps). The test people are Sam, Jordan, Alex, Riley, Casey, Morgan and Taylor; Sam owns The Usuals. Use two phones, Sam's on Central and a second, as each friend, on Eastern.

**1. Eastern reads 9 PM.**
1. As Sam, on a phone set to Central, tap + and choose Poll the group. Name it "Game night", offer Friday, Saturday and the Friday after, set 8 PM, and tap Send poll.
2. Expect the poll's page: "Picking a day" and "Day not set yet · 8 PM".
3. Open the app as Jordan on a phone set to Eastern. Pull Home down and open Game night. Expect "Day not set yet · 9 PM".
4. Tap Can on Saturday. Expect it to show at once, and the count to rise.
5. As Sam, pull the page down. Expect Saturday's count to include Jordan.
6. Set Jordan's phone to Central and open the app. Expect 8 PM.

**2. Changing a vote, and only the host's Pick and Nudge.**
1. As Jordan, change Saturday to Can't, then to Can. Expect each tap to show at once.
2. Open Game night as Jordan, Alex and Casey. Expect no Pick, no Nudge, no RSVP and no More.
3. As Sam, expect "Pick the day" with Pick on each day still to come, a row for each friend who hasn't answered with Nudge, and More with Cancel only.
4. Tap Nudge on Casey. Expect the plane, then a greyed Nudged. As Casey, expect a nudge row in the bell with Vote.
5. As Sam, tap Pick on Saturday, then Set the date. Expect the page to turn into the event, and the toast "Date set. N friends are marked Going."
6. On Jordan's phone, which still shows the poll, tap Can't on a day. Expect no error toast, and the page to become the event with Jordan Going.

**3. After the pick, the push.** Needs Firebase.
1. Before step 5 above, turn notifications on for Jordan, Casey and Alex, and lock their phones.
2. When Sam taps Set the date, expect a push on each locked phone, and none on Sam's. Expect Jordan's to read the day and 9 PM on Eastern.
3. Tap Casey's push. Expect the event, with RSVP unanswered (she was asked). Jordan and Riley are Going.
4. Open the bell as each friend. Expect a "day picked" row.
5. When Sam made the poll, each friend should have had a "new poll" push with Vote.

**4. The smallest phone's grid.**
1. On the smallest phone you have (an iPhone SE or a small Android phone), make a poll of 5 days. Have all six friends vote differently.
2. Open See everyone's answers. Expect seven names down the side, five days across, and no sideways scroll.
3. Turn text to its largest in the phone's Settings and open it again. Expect names to shrink together, none to read "S…", and no scroll sideways.

**5. A poll of 1 day, and a sixth.**
1. In Start a poll, add one day. Expect Send poll off, with "Add a name and at least 2 days. You can offer up to 5."
2. Add days to 5. Expect the Add tile to go.
3. Remove one. Expect the Add tile back.

**6. The date picker, on both platforms.**
1. On an iPhone, tap Add. Expect the phone's own wheels, opening from today on, no day in the past. Close them and expect the day showing to be added.
2. On an Android phone, tap Add. Expect Material's calendar, starting today, with past days greyed. Tap OK and expect the day added.
3. Tap Add again. Expect it to open on the day after the last one offered.
4. Pick a day already offered. Expect it offered once.

## Checks, Dec 1

- `python3 scripts/check_all.py` (names, references, Dart rules, release guards, push words) and `flutter analyze`: clean.
- `flutter test`, the whole suite except the `system_tz` tag: 3,420 passed, 17 skipped.
- `supabase test db`, after a reset: 1,836 passed in 45 files (191 new). `db lint` and `db advisors --type security`: no issues.
- The local-stack poll test (`test/local_stack/date_poll_local_stack_test.dart`): 6 passed.
- `/rls-audit`: passes. `/design-check` on every screen: no must-fix; two should-fixes on Motion 22 fixed, with tests that fail without them.
- Not run: real phones, live, a real push, `send-push` under Deno, the native builds.

## Where the next sprint picks up

Sprint 8 · Crew and birthdays, finished (week of Dec 21):

1. Caleb's part on Sprint 7: decisions 6 to 29, the six new server function names, then live (Sprint 7's migration, after Sprint 6's) and the phone steps.
2. Restate Sprint 8's entry (`/sprint 8`).
3. Set the builders' names and interfaces first, as Sprints 6 and 7 did.
