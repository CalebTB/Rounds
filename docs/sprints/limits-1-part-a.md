# Raised limits piece 1 · Part A · Limits on the server

Built Dec 25, 2026 on `limits-1/server`, from the approved raised limits and search plan (Caleb, Dec 25, 2026), piece `limits-1`, Part A. The plan is `docs/sprints/limits-search-plan.md`. Cut from `dev` at `0cd1bd4`, with the pass (pull request 165) in it; `dev` was merged in once search (pull request 164) was there. Pull request 166 into `dev`: "Limits 1 · Part A: limits on the server".

The close folds this note into the piece's own note.

## What was built

Builds 1, 2 and 5, and the server side of Builds 3. No screen, and nothing under `lib/`.

| Limit | Free, as before | Rounds+ | Where the server checks it |
| --- | --- | --- | --- |
| Crew chat | Cleared after 365 days | Kept | `clear_old_group_chats` |
| Reactions | The six | Any one emoji | `react_to_message`, `react_to_group_message` |
| Wishlist | 10 links | 30 | `wishlist_place_item` |
| Chat poll | 6 choices | 12 | `start_chat_poll` |
| Find a date | 5 days | 10 | `create_poll`, `enforce_poll_max_days` |

- **Builds 1.** `group_limit(group_id, limit_key)` is the one place a limit is read: `app_config`'s key, or its `plus_` key while `group_has_plus` says yes. `group_limits(group_id)` is what a phone asks.
- **Builds 2.** The nightly clear skips a group with Rounds+. A group that never had it is cleared exactly as before.
- **Builds 5, the lapse.**
  - Limits go back at once. What is over them stays, and is refused only when something is added.
  - Crew messages older than a year lock: nobody reads them, their polls or their headcounts, or adds to them. They open the moment the group has Rounds+ again.
  - They are deleted 60 days after the pass ended, and never sooner than 14 days after a grey line in the crew chat says so.

Every file this part touched:

| File | Why |
| --- | --- |
| `supabase/migrations/20261225233000_plus_limits.sql` | New |
| `supabase/migrations/20261225233500_locked_crew_cards.sql` | New: what the access audit found |
| `supabase/migrations/20261225234000_search_skips_locked.sql` | New: search leaves out locked messages |
| `supabase/tests/plus_limits_test.sql` | New, 212 checks |
| `supabase/tests/crew_access_test.sql` | Its list of every security definer function gains three |
| `docs/names.json` | The ten new functions |
| `docs/spec/v1-feature-spec.md` | The `app_config`, `message_reactions` and `group_messages` rows, and the "Updated Dec 25" line (Caleb's yes, Dec 25, 4:30 PM Central) |
| `docs/sprints/limits-1-part-a.md` | This note |

## What was left out, and why

- **Everything on the phone:** the emoji picker (Part B); the wishlist, poll and Find a date screens, the "more with Rounds+" lines and the crew chat's line (Part C).
- **The event chat's month:** it is `photos-2`'s.
- **The push for an emoji reaction.** `send-push` has words for the six only, so an emoji reaction is saved and shown but pushes nothing yet. Its words belong in the strings file, which Part B owns.
- **The spec's `wishlist_items` row** still says up to 10 links. Caleb's yes covered the settings, reaction and crew chat rows only.

## Schema changes

- `20261225233000_plus_limits.sql`: no new table. `app_config` keys `plus_wish_links_max_count` (30), `plus_poll_choices_max_count` (12), `plus_poll_max_days` (10), `crew_chat_lapse_days` (60), `crew_chat_warn_days` (14). Functions `group_limit`, `wishlist_limit`, `group_limits`, `is_emoji`, `group_plus_until`, `crew_chat_locks_before`, `crew_chat_locked`, `my_locked_crew_chats`, `crew_chat_clears_at`, `refuse_locked_crew_message`. Changes `react_to_message`, `react_to_group_message`, `start_chat_poll`, `create_poll`, `enforce_poll_max_days`, `wishlist_place_item` and `clear_old_group_chats`; the read policies of `group_messages` and `chat_polls`; and the reaction check on both reaction tables. New error RD105 `plus_only`.
- `20261225233500_locked_crew_cards.sql`: changes `refuse_locked_crew_message`, and adds its triggers on `headcounts` and `chat_polls`.
- `20261225234000_search_skips_locked.sql`: changes `search_group`, which read the crew chat as its owner and so still found locked messages.

RD106 and RD107 were set aside for this part and not used.

## Decisions made along the way

All defaults, for Caleb to change.

- **A1: a wishlist takes the best limit of the groups its owner is in.** One list serves every group, so being in one Rounds+ group gives 30.
- **A2: Secret Santa's wish lists stay at 10 links.** The plan's table says Wishlist, and Santa's is its own list.
- **A3: any emoji works in the crew chat and in the group's event chats.** A one-off event has no group, so it has the six.
- **A4: an emoji given with Rounds+ stays after a lapse.** It can be taken back or changed for one of the six, not for another emoji.
- **A5: the warning is a grey line in the crew chat, 14 days before the first message goes, with no push.** The plan asks for a warning and gives no number. Nothing is deleted without one: if the line goes out late, the deletion waits its 14 days.
- **A6: a refund or the buyer leaving in Apple's grace days starts the 60 days then.** Otherwise they start when the pass or its grace days ran out.
- **A7: a locked message can still be taken away by whoever wrote it,** and so can your own reaction, answer or vote. Someone's own words stay theirs to delete.
- **A8: a year after the pass ended, the group is a free group like any other:** messages sent since clear at a year with no warning, as they do today.

## Names added or changed

The ten functions above, all in `docs/names.json`.

## For the other parts

- **Both screens parts:** `group_limits(group_id)`, for a member (RD001, RD006), gives:

  ```json
  {"has_plus": false, "any_emoji": false,
   "wish_links_max_count": 10, "poll_choices_max_count": 6, "poll_max_days": 5,
   "with_plus": {"wish_links_max_count": 30, "poll_choices_max_count": 12, "poll_max_days": 10},
   "crew_chat": {"keep_days": 365, "locked_before": null, "clears_at": null}}
  ```

  - `wish_links_max_count` is the caller's own, from all their groups. `with_plus` is for the "more with Rounds+" lines.
  - `crew_chat.keep_days` is null while the chat is kept. `locked_before` and `clears_at` are set only when something is locked.
  - Read it again when `group_passes` changes live, and when a screen opens: a lapse by time sends no change.
  - A one-off has no group: keep reading `app_config` for it, and for someone in no group.
- **B, reactions:**
  - Send the emoji itself as `reaction`. RD105 means the group doesn't have Rounds+; 23514 means it isn't one emoji.
  - `ChatReaction.fromWire` gives null for an emoji, so today's app leaves it out without failing. 1.6 phones in a Rounds+ group won't see emoji reactions.
  - Send it as the keyboard gives it. A heart with and without its color mark are two texts, so count them as one on the phone if both turn up.
  - Add the push's words to the strings file and to `reactionKey` in `supabase/functions/send-push/words.ts`.
- **C, screens:** the warning line is a system message with `data` `{"line": "chat_clearing", "clears_at": "<moment>"}`. It stays in the chat after a renewal, so word it so that it still reads true. Until C is built, a phone leaves the line out but counts it as unread.
- **Search:** its latest definition is in `20261225234000_search_skips_locked.sql`. A later change to `search_group` starts from that one.
- **Photos (`photos-1` Part A):** its migration, `20261225230000`, is dated earlier too. Whichever merges second must carry the later date.

## Known bugs and rough edges

- **A locked poll or question can be handed back to the person who sent it,** if their phone repeats the very same send, or closes one that was already closed. It reaches nobody else, and changes nothing.
- **A locked message can still be reported** by someone whose phone remembers its id. The words go to the report, never back to them. Kept for safety.
- **`group_has_plus` answers for any group id,** as the pass decided (its A9). The audit noted it again.

## Done-when checks

| Line | Result | How |
| --- | --- | --- |
| Each limit holds on the server for free and Rounds+ groups | Passed | `plus_limits_test.sql`: at the limit and one over, free, Rounds+, grace days, lapsed, another group, a one-off |
| Nothing a free group can do today is taken away | Passed | The same file, and every older test file unchanged but for one list |
| A Rounds+ group's crew chat keeps a message older than a year, with the clock moved | Passed | The clear run as of now, ten days on and five years on |
| Lapse behaves as written | Passed | The same file: stays, can't be added to, locks, opens again, warned, cleared |
| Screens match their boards | Not this part | |

## Phone steps

None for this part. For the close, on staging with the test switch on: as a member, `select public.set_test_plus('<group id>', 'active')`, then `'lapsed'`, and watch the limits and the crew chat follow.

## Checks

- Database tests, on a scratch Postgres 16 with pgTAP built from every migration (no Docker in this session): 0 of 109 files failed, with `dev` merged in. `plus_limits_test.sql`: 212 of 212.
- `python3 scripts/check_all.py`: clean.
- **Access audit** (`rls-auditor`, Dec 25), of the first migration: no way found to read a locked message, poll or headcount directly, to go over a limit, or to make the clear delete early. It found that a remembered id still let someone make an event from a locked headcount, close a locked card and be given its question, or mark something as made from a locked message. The second migration refuses all three, with tests. It was run again over the second and third migrations: no way found to read, find, answer or build on someone else's locked message. What it did find is the two locked-message lines under "Known bugs and rough edges", and that an error code can say a remembered card is closed or became an event.
- Timed on a crew chat of 40,000 messages, half of them locked: the newest 50 in under 2 ms, the chat's summary in about 95 ms.
- `flutter analyze` and the Flutter tests: not run here, no Dart file changed. `supabase db lint` and the security advisors: not runnable here. CI runs them all.
- Not tested: Realtime with a locked message (no Realtime server here; it follows the same read policy).
