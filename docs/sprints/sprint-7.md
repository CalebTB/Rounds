# Sprint 7 · Find a date

Dates: Dec 1 to. Status: in progress.

Branch `sprint-7/find-a-date`, cut from `main` at 1fd93da (Sprint 6 merged, PR 11).

## What was built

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
