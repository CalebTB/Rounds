# Chat piece 5 · Part A · Server

Built Dec 15, 2026 on `chat-5/server`, cut from `dev` at `e8e2c6a`. From the chat-5 plan (approved by Caleb on Dec 14, 2026), Part A, built side by side with the other parts of pieces 4 to 6 as `chat-4-6-together.md` sets out. The plans are committed by Chat piece 4's groundwork part (G), not here. This part has no pull request of its own: the piece's join merges it onto `chat-5/live-cards` and opens "Chat 5 · Live cards" into `dev`.

The close folds this note into the piece's note.

## What was built

The server half of Builds lines 1 to 4, 6 and 8, and all of Done when line 7.

- **`chat_card_events(event_ids uuid[])`**, the one read for the chat's event card and date poll card. For each event in `event_ids` that the caller reaches, one row:
  - `event_id`, `title`, `state` (`open`, `polling` or `cancelled`), `starts_at`, `starts_on`, `place_name`, `address`
  - `going`, `maybe`, `no`, and `going_faces`, `maybe_faces`, `no_faces` (up to five ids each, the newest answer first)
  - `my_answer`, `answered`, `asked`
  - `days`: null unless polling; else each day `{option_id, starts_at, starts_on, can, mine}`, earliest first
  - `host_id`, the event's `creator_id`, so only the host's phone shows piece 6's row
- **`date_poll_votes` joins Realtime**, so a vote lands live on every phone with the card open.
- **Tests:** `supabase/tests/chat_card_events_test.sql` (43). Three existing lists learned the new names: the security definer list in `crew_access_test.sql`, and the Realtime lists in `crew_finish_access_test.sql` and `events_finish_access_test.sql`.

## What was left out, and why

- No phone code. The cards are Part B's.
- No new table, column, policy or write. The cards answer through the `rsvps` write and `vote_on_poll`, as the event page does (Decided).
- Nothing was deployed. The migration reaches staging only when the piece merges into `dev`.

## Schema changes

| Migration | Adds | Changes |
| --- | --- | --- |
| `20261215053000_chat_card_events.sql` | function `chat_card_events` | `date_poll_votes` added to the `supabase_realtime` publication |

### Errors

| Code | Name | Raised by | When |
| --- | --- | --- | --- |
| RD080 | too_many_ids | `chat_card_events` | more than 50 ids in one call |

Reused: RD001 not_signed_in. RD081 to RD084 stay set aside for this piece, unused. The next free code after the ranges set aside for pieces 4 and 5 is **RD085**.

## Decisions made along the way

All are defaults, waiting on Caleb.

- **5A1. The row's shape is G's.** The columns are the ones Chat piece 4's groundwork part (G) wrote into its part note and the phone's `ChatCardEvent` model, with `host_id` added at G's ask. Rows come in `event_ids`' order, and an id given twice comes once. Empty face lists are `{}`, never null. A null or empty `event_ids` returns no rows.
- **5A2. Who is counted.** Counts, faces, `answered` and `asked` count only people the event still reaches (`event_audience`): its group's active members, cut to its circle's people when it has one, a one-off's host, and its claimed guests. Someone who answered and then left the group isn't counted, as on the event page's guest list (`event_people`). Web guests have no account and aren't counted.
- **5A3. Blocks are one way,** as in the crew chat and chat polls. The caller's own blocks hide the people they blocked from every count, face and `asked`. Someone who blocked the caller is still counted. So "6 of 9 answered" leaves a blocked person out of both numbers.
- **5A4. `answered` for a date poll** is everyone asked with at least one vote on its days. The host's own votes count: `create_poll` marks the host Can on every day, so the host has always answered.
- **5A5. Security definer.** The read runs as its owner, because `asked` needs `event_audience`, which only the owner may run, and a guest on a group event can't read that group's members. The caller is checked first, and every row is cut to `my_event_ids()`, `can_see_event`'s rule for many events at once. `search_path` is pinned, as everywhere.
- **5A6. At most 50 ids** a call (RD080), as G set. A chat's loaded page of messages holds far fewer cards.
- **5A7. `date_poll_votes` keeps its key** (`option_id`, `user_id`) and the default replica identity, as `rsvps` does. No `event_id` column was added for Realtime filters: the card already has its days' ids, so a listener filters on `option_id=in.(…)`. Realtime sends a delete to every listener with the key alone (piece 1's `/rls-audit`). Votes are only upserted, so a delete comes only from a cascade: a day, an event or an account going. The phone treats a delete only as "read the card again", as the plan says.

## Names added or changed

- `chat_card_events`, under `server_functions` in `docs/names.json`.

## For the other parts

- **Part B (the cards):** call `chat_card_events` with the event ids of the `event_made` and `poll_started` lines on screen, at most 50 a call. A missing row means "keep the grey line". `state` reads `open` for a scheduled event. Listen to `date_poll_votes` filtered by `option_id=in.(…)` from `days`, and to `rsvps` by `event_id`. On any change, including a delete, read the card again.
- **Piece 6 (host row):** `host_id` is on the row.
- **The join:** this migration's timestamp is `20261215053000`. If 4A's migration merges first with a later timestamp, rename this file to come after it, as chat-1's join did. The three test files above each changed one list; if 4A changes the same lists, keep both sides.

## Known bugs and rough edges

- Reading `date_poll_votes` directly (as the event page does) still shows a blocked person's vote. Only the card's counts leave it out. That is the event page's behaviour today, unchanged here.

## Done-when checks

- **7. Passed** in `chat_card_events_test.sql`, as the seven test people and signed out: Sam, outside a circle, gets no row for its event; Riley, in another group, and Casey, who left, get none for The Usuals' events; Taylor, with no profile, gets none; Morgan gets none for another group's event, a one-off he isn't on, or a circle he isn't in; a one-off's claimed guest gets its row. Jordan, who blocked Morgan, has Morgan left out of every count, face, `answered` and `asked`, and of a poll day's Can count. Morgan still reads his own answer counted. Signed out, the function can't be run; signed in with no person it raises RD001.
- The server half of lines 1 to 4 and 6 is tested there too: the event card's counts, faces and the caller's answer; an answer or vote changing the read at once; a date poll's days, Can counts and the caller's votes; a picked poll reading as an open event with no days; a cancelled event keeping its row as `cancelled`.
- Lines 1 to 6, 8 and 9 on the phone are Part B's and the close's.

## Phone steps

None of its own. Part B's steps cover the cards, and the live counts need Realtime on staging.

## Checks

- **Database tests:** all 90 files were run against a local Postgres 16 with every migration and the seed applied. There is no Docker in this session, so it stood in for the Supabase stack, with stand-ins for `auth`, `storage`, `vault`, pg_cron and pg_net. 88 passed. The other two fail the same way before this change, for this stand-in only: `devices_and_inbox_test.sql` needs pg_net's queue table, and `events_text_rules_test.sql` (2 of 39) needs the real stack's regex behaviour for invisible characters. GitHub CI runs the real stack, the lint and the advisors at the join's pull request.
- `python3 scripts/check_all.py`: clean.
- `flutter analyze` and `flutter test`: not run. This part changes no Dart file.
- `supabase db lint`: not run here (no Supabase CLI). CI runs it.
- `/rls-audit` (the `rls-auditor`, scoped to this migration, against the same local database): no must-fix and no should-fix. Signed-out callers can't run the read, every row is cut to the events the caller reaches, the caller's blocks reach every count, the definer's `search_path` is pinned, and `mine` and `my_answer` read only the caller's own rows. Realtime deletes on `date_poll_votes` carry the key alone, exactly as `rsvps` already does. It could not see real Realtime delivery or real PostgREST and JWT handling.
