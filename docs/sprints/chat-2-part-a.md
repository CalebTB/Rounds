# Chat piece 2 · Part A · Schema

Built Dec 13, 2026 on `chat-2/crew`, from `docs/sprints/chat-2-plan.md`, Part A. The whole piece goes on one branch and one pull request into `dev` (Decided), so this part has no pull request of its own.

The close folds this note into `docs/sprints/chat-2.md`.

## What was built

The server half of Builds lines 1 to 19, and line 21.

- **Migration** `supabase/migrations/20261213230057_crew_chat.sql`, the crew chat:
  - `group_messages`: one crew chat per group, kinds `text`, `system`, `headcount`, `poll` and `event`, with `reply_to_id` and `data.mentions` from the start. Read by the group's active members (`is_group_member`), less the messages of anyone the reader blocked (one way). Never written from the phone. In Realtime.
  - `group_message_reactions` (in Realtime) and `group_chat_state` (mute and last read).
  - `send_group_message`, `delete_group_message`, `report_group_message`, `react_to_group_message`, `take_back_group_reaction`, `set_group_chat_muted`, `mark_group_chat_read`, `group_chat_summary`, `clear_old_group_chats` (pg_cron, nightly at 03:41 UTC, `crew_chat_keep_days` = 365).
  - Notification kind `crew_message`: one bell row per person per crew chat, merged as `chat_message` is, keyed by the group. Muting the crew chat or the whole group (`memberships.muted`) means no push, but the row is still written. `chat_reaction` and `chat_mention` also work on a crew message: no event, with the group set.
  - `device_tokens.app_version`, and `register_device` takes an optional fourth argument. The three-argument call still works and saves null. `app_config.crew_pushes_min_app_version` = `"1.6.0"`.
  - `send_message` drops a mention of someone blocked either way, and may answer a poll's line.
  - `reports.message_id` can name a message in either chat. `resolve_report` finds a crew message's group.
  - `push_message_texts`, for send-push: a message's words from either chat, or a card's question.
- **Migration** `supabase/migrations/20261213230058_headcounts_and_chat_polls.sql`, the headcount and polls:
  - `headcounts`, `headcount_answers`, `chat_polls`, `chat_poll_choices`, `chat_poll_votes`. Each has row-level security and can only be read from the phone. Every table but the choices is in Realtime.
  - `ask_headcount`, `answer_headcount`, `close_headcount`, `headcount_to_event`, `start_chat_poll`, `vote_in_chat_poll`, `close_chat_poll`.
  - In an event chat, a poll's message is a grey line: `event_messages` kind `system`, `data {line: 'poll', poll_id, actor_id}`. `react_to_message`, `delete_message` and `report_message` learn it.
  - `check_rate` gets a new kind, `answers` (`rate_answers_max_count` = 300), shared by answers and votes. New `app_config` keys: `poll_choices_max_count` (6) and `poll_choice_max_length` (40).
- **send-push**: crew words, the version check (`versions.ts`), the card words, and message words read through `push_message_texts`. Push data for a crew push carries `group_id` and no `event_id`.
- **Push words** in `lib/l10n/app_en.arb`: `pushCrewMessage*`, `pushCrewHeadcount*` and `pushChatPoll*`. They were exported to `push_words.json` and added by hand to `lib/l10n/generated/`, because Flutter isn't run locally.
- **Tests**: `supabase/tests/crew_chat_test.sql` (131) and `supabase/tests/headcounts_and_polls_test.sql` (152), with the existing tests' lists updated. send-push has the new `versions_test.ts` and new cases in `words_test.ts`, `send_pending_test.ts` and `postgrest_store_test.ts`.

## What was left out, and why

- `/rls-audit` wasn't run: this thread can't start the `rls-auditor` subagent. The close runs it, as the plan says.
- No phone code; that is Parts C to E. Nothing was deployed, and send-push reaches staging only with the merge.

## Schema changes

| Migration | Adds | Changes |
| --- | --- | --- |
| `20261213230057_crew_chat.sql` | tables `group_messages`, `group_message_reactions`, `group_chat_state`. Functions `send_group_message`, `delete_group_message`, `report_group_message`, `react_to_group_message`, `take_back_group_reaction`, `set_group_chat_muted`, `mark_group_chat_read`, `group_chat_summary`, `clear_old_group_chats`, `push_message_texts`, `reports_forget_messages` (trigger). Column `device_tokens.app_version`. Kind `crew_message`. Cron job `clear_old_group_chats`. Config `crew_chat_keep_days`, `crew_pushes_min_app_version` | `notify_people`, `send_message`, `register_device` (now 4 arguments), `resolve_report`, the `notifications_claim_chat_pushes` trigger (now `crew_message` too). `reports` loses `reports_message_id_fkey`; `reports_one_open_per_person` is redefined (A2) |
| `20261213230058_headcounts_and_chat_polls.sql` | tables `headcounts`, `headcount_answers`, `chat_polls`, `chat_poll_choices`, `chat_poll_votes`. Functions `ask_headcount`, `answer_headcount`, `close_headcount`, `headcount_to_event`, `start_chat_poll`, `vote_in_chat_poll`, `close_chat_poll`, `chat_polls_take_line` (trigger). Config `poll_choices_max_count`, `poll_choice_max_length`, `rate_answers_max_count` | `check_rate` (kind `answers`), `push_message_texts`, `react_to_message`, `delete_message`, `report_message`. Constraint `group_messages_card_names_its_row` |

### Errors

| Code | Name | Raised by | When |
| --- | --- | --- | --- |
| RD065 | already_an_event | `headcount_to_event` | the headcount is already an event. No second event is made |
| RD066 | card_not_found | `answer_headcount`, `close_headcount`, `headcount_to_event`, `vote_in_chat_poll`, `close_chat_poll` | no such headcount, poll or choice; the caller can't read its chat; or the caller blocked whoever asked it |
| RD067 | card_closed | `answer_headcount`, `vote_in_chat_poll`, `headcount_to_event` | it is closed |
| RD068 | not_asker | `close_headcount`, `close_chat_poll` | someone other than whoever asked tries to close it |
| RD069 | bad_choices | `start_chat_poll` | fewer than 2 choices, more than `poll_choices_max_count`, or a choice that is empty or null |
| RD070 | nobody_in | `headcount_to_event` | nobody in the group has answered In |

Reused: RD001 not_signed_in, RD006 not_a_member (crew chat functions, for no such group or not an active member), RD007 event_not_found, RD008 event_id_taken, RD015 event_cancelled, RD027 message_not_found, RD028 not_your_message, RD029 not_reportable, RD030 client_id_taken, RD047 too_many_writes, RD062 bad_reply, RD063 bad_mentions, RD064 not_reactable. 23514 is a bad text, choice, version, answer or reaction, or a poll in no chat or two. 23502 is a missing client_id or muted. The next free code is **RD071**.

## Decisions made along the way

All are defaults, waiting on Caleb.

- **A1.** `reports.message_id` did have a foreign key to `event_messages` (Sprint 9), although the plan says it has none. It is dropped. A statement trigger on each chat now sets `message_id` to null when the message goes, as the key's `set null` did, so a crew message's report goes in the same column. The phone already hides reported messages by `message_id`, and that works for both chats.
- **A2.** A bug from before this piece: `reports_one_open_per_person` allows one open report per person per reported person where `message_id` is null. Two deleted messages from the same sender, both reported by the same person, both end up with a null `message_id`. Before, that broke the delete, a cancel or the 7-day clear with a unique violation. The index now counts only member reports (`message_body is null`). It is tested, because the crew chat's clear would hit the same bug.
- **A3.** `group_message_reactions`, `headcount_answers` and `chat_poll_votes` have their own random `id` as their key. Realtime sends a delete to every listener with the key alone, so a delete names no person or message. For the Realtime filters, these columns are copies: `headcount_answers.group_id`, `chat_polls.event_id`/`group_id` and `chat_poll_votes.event_id`/`group_id`. **These differ from the spec rows**, which have no `id` on those three tables and no copied chat columns: please add them to `docs/spec`.
- **A4.** `card_not_found` (RD066) covers headcounts, polls and choices alike, so the app can treat "gone or hidden" the same way for every card.
- **A5.** A poll's question has the same limit as a headcount's, `event_title_max_length` (60), and the same one-line rules as an event title. `poll_choice_max_length` is 40, the same as `slot_label_max_length`. Choices follow the same one-line rules.
- **A6.** Rate limits: asking a headcount or a poll counts as `messages`. Answering, changing, taking back and voting share the new kind `answers` (300 an hour). `headcount_to_event` counts `events` itself, because the events insert trigger only counts the phone's own inserts. Closing and deleting aren't counted, as in the event chat.
- **A7.** A mention of someone blocked either way is dropped without an error, in both `send_message` and `send_group_message`. An error would tell the sender about the block. A mention of someone outside the group, or someone who left, is still RD063.
- **A8.** `headcount_to_event` takes the same arguments as `create_event`, minus the group, which is the headcount's. It refuses a closed headcount (RD067), one with nobody In (RD070), and a `new_event_id` that is already used, even by the caller's own event (RD008). A retry with the same `new_event_id` returns the event. Marked Going: the In people who are still active members and reached by the event (a circle's event reaches only the circle), except anyone blocked either way with the maker. The grey line and the event card aren't pushed, because the new event sends `event_new` itself.
- **A9.** An event chat's poll line carries `actor_id` as well as `line` and `poll_id`, so the asker's own poll doesn't count as unread for them. It can be reacted to (the push goes to the asker), replied to, deleted by its asker and reported by anyone else (the report names the asker and keeps the question).
- **A10.** Reactions are allowed on every crew message but a grey line, so cards and the event card too. A crew reply can answer text, a headcount or a poll. Delete and report work on text, headcounts and polls; the event card and grey lines are refused (RD028, RD029). The event card's `user_id` is whoever made the event, so it is hidden from anyone who blocked them.
- **A11.** Push words: a crew push's title is the group's name (`data.group_name`). `pushChatPoll` covers polls in both chats. A reaction or mention on a crew message uses the event chat's words, with the group's name as the title. The version check covers `crew_message`, a reaction or mention with no event, and a `chat_message` push for a poll. `app_version` is `major.minor.patch`; anything else, or null, counts as older than everything. A three-argument re-register sets it back to null.
- **A12.** `crew_message` is also muted (no pending, no push) by `memberships.muted`, as well as by `group_chat_state.muted`. send-push skips a muted group's rows anyway.
- **A13.** `group_chat_summary` has the same columns as `chat_summary`, so `ChatRoom` code can share it. For a non-member it raises RD006 (`chat_summary` returns nothing). It counts a grey line with no `actor_id` as unread; the null check was fixed there.
- **A14.** `start_chat_poll` returns the `chat_polls` row, not the message. The row names the message (`event_message_id` or `group_message_id`), and the message arrives in Realtime. `ask_headcount` returns the card's `group_messages` row (`data.headcount_id`).
- **A15.** If a poll in an event chat goes without its line (its asker deletes their account), a trigger takes the line too, so no line points at a missing poll.
- **A16.** The clear counts 365 days of 24 hours from `created_at` and runs nightly at 03:41 UTC.

## Audit fixes

From the `/rls-audit` of the two migrations above. Both are committed, so the fixes are in a third, `supabase/migrations/20261213233320_chat_2_audit_fixes.sql`, which replaces the functions and the policy. It adds no table, function, grant or error code, so `docs/names.json` and the security definer lists are unchanged. Tests: `supabase/tests/chat_2_audit_fixes_test.sql` (37), each checked to fail without the migration (12 of them do) and pass with it.

- **A17.** `headcount_to_event` for a circle's event writes no grey line and no event card in the crew chat. The whole group reads the crew chat, so the line's title ("Surprise party for Sam") reached people outside the circle. The headcount still closes and keeps its `event_id`; someone outside the circle can't read that event (`can_see_event`), so their phone shows the card simply as Closed. The function's comment says so. Tested: no line or card, Sam, outside the circle, finds the title in no crew message, his crew chat summary or his bell rows, and reads the headcount as closed.
- **A18.** `group_messages`' read policy also hides a grey line (no `user_id`) whose `data.actor_id` is someone the reader blocked. The `headcount_event` line already carried `actor_id`. A block is still one way: the blocked person reads the line. `group_chat_summary` runs as its caller, so it follows. Tested.
- **A19.** `resolve_report`'s fallback group, when the reported crew message is gone, is picked in a fixed order: the shared group the reporter joined first (`joined_at`), then group id. Tested with Book Club made Sam's first group.
- **A20.** `notify_people`'s `chat_reaction` on a crew message also skips anyone who muted the whole group (`memberships.muted`), as its comment said. send-push already skipped those rows; now no row is written. Tested.
- **A21.** `send_message` and `send_group_message` refuse a reply (RD062 `bad_reply`) to a poll line or a card whose asker the caller blocked: by `data.actor_id`, the poll's `asker_id` or the headcount's `asker_id`, besides the message's `user_id`. In the crew chat a card always has its asker as `user_id` (`group_messages_system_has_no_user`), so the new check matters for the event chat's poll line. Tested.

Left as documented, no change:

- A block made after a bell row is written doesn't stop its pending push, the same as the event chat.
- `take_back_group_reaction` has no membership check: it only deletes the caller's own rows.
- Someone the asker blocked can still make the asker's headcount an event: a block is one way.

## Names added or changed

In `docs/names.json`:

- Tables: `group_messages`, `group_message_reactions`, `group_chat_state`, `headcounts`, `headcount_answers`, `chat_polls`, `chat_poll_choices`, `chat_poll_votes`.
- Server functions: `send_group_message`, `delete_group_message`, `report_group_message`, `react_to_group_message`, `take_back_group_reaction`, `set_group_chat_muted`, `mark_group_chat_read`, `group_chat_summary`, `clear_old_group_chats`, `push_message_texts`, `reports_forget_messages`, `ask_headcount`, `answer_headcount`, `close_headcount`, `headcount_to_event`, `start_chat_poll`, `vote_in_chat_poll`, `close_chat_poll`, `chat_polls_take_line`.
- Notification kind: `crew_message`.

## For the other parts

Every function is granted to `authenticated` only. Arguments are named as shown (PostgREST calls them by name).

**Crew chat** (`group_messages` rows have the same shape as `event_messages`, with `group_id` instead of `event_id`):

| Function | Returns | Errors |
| --- | --- | --- |
| `send_group_message(group_id uuid, client_id uuid, body text, reply_to_id uuid = null, mentions uuid[] = null)` | the `group_messages` row | RD001, RD006, RD030, RD062, RD063, RD047, 23514, 23502 |
| `delete_group_message(message_id uuid)` | void | RD001, RD027, RD028 |
| `report_group_message(message_id uuid)` | the report's id (uuid) | RD001, RD027, RD029, RD047 |
| `react_to_group_message(message_id uuid, reaction text)` | the `group_message_reactions` row | RD001, RD027, RD064, RD047, 23514 |
| `take_back_group_reaction(message_id uuid)` | void | RD001 |
| `set_group_chat_muted(group_id uuid, muted boolean)` | the saved boolean | RD001, 23502, RD006 |
| `mark_group_chat_read(group_id uuid)` | the previous `last_read_at` (null the first time) | RD001, RD006 |
| `group_chat_summary(group_id uuid)` | one row: `last_message_id, last_message_kind, last_message_user_id, last_message_body, last_message_data, last_message_at, unread_count, chat_muted, chat_read_at` (the `last_*` columns are null when the chat is empty) | RD001, RD006 |

**Headcount and polls:**

| Function | Returns | Errors |
| --- | --- | --- |
| `ask_headcount(group_id uuid, client_id uuid, question text, day date = null)` | the card's `group_messages` row, kind `headcount`, `data.headcount_id` | RD001, RD006, RD030, RD047, 23514, 23502 |
| `answer_headcount(headcount_id uuid, answer text)` with `in`, `maybe`, `out`, or null to take it back | the `headcount_answers` row, or null | RD001, RD066, RD067, RD047, 23514 |
| `close_headcount(headcount_id uuid)` | the `headcounts` row | RD001, RD066, RD068 |
| `headcount_to_event(headcount_id uuid, event_title text, event_starts_at, event_starts_on, event_place_name, event_address, event_note, secret_santa_on, new_event_id, event_time_zone, event_repeat_unit, event_repeat_every, bring_list_on, event_circle_id, event_guests_on)`: all but the first two are optional, with the same names and types as `create_event`'s | the event's id | RD001, RD066, RD065, RD067, RD070, RD008, RD047, and `create_event`'s (RD049, 23514) |
| `start_chat_poll(client_id uuid, question text, choices text[], many boolean = false, event_id uuid = null, group_id uuid = null)`: exactly one of `event_id` or `group_id` | the `chat_polls` row | RD001, 23514, RD007, RD006, RD030, RD015, RD069, RD047, 23502 |
| `vote_in_chat_poll(choice_id uuid)`: toggles the choice; in a one-pick poll the vote moves | true when the caller now picks it, false when taken back | RD001, RD066, RD067, RD047 |
| `close_chat_poll(poll_id uuid)` | the `chat_polls` row | RD001, RD066, RD068 |
| `register_device(device_token, device_platform, device_time_zone, device_app_version text = null)` | void | as before, plus 23514 for a version that isn't `major.minor.patch` |

**Rows the app reads:**

- A crew card: `group_messages.kind` is `headcount` (`data.headcount_id`), `poll` (`data.poll_id`) or `event` (`data.event_id`, `data.headcount_id`), with an empty `body`. The grey line when a headcount becomes an event: kind `system`, `data {line: 'headcount_event', actor_id, actor_name, title, event_id, headcount_id}`.
- A poll in an event chat: `event_messages` kind `system`, `user_id` null, `data {line: 'poll', poll_id, actor_id}`. A 1.6 phone shows it as a poll card; a 1.5 phone leaves it out.
- `headcounts`: `id, message_id, group_id, asker_id, question, day, closed_at, event_id`. `headcount_answers`: `id, headcount_id, group_id, user_id, answer, updated_at`. `chat_polls`: `id, event_message_id, group_message_id, event_id, group_id, asker_id, question, many, closed_at`. `chat_poll_choices`: `id, poll_id, position (from 1), label`. `chat_poll_votes`: `id, choice_id, poll_id, event_id, group_id, user_id, created_at`.
- Bell row `crew_message`: `event_id` null, `group_id` set, `data {group_name, actor_name, message_count, sender_ids, pending | sending}`. Push data for every crew push: `kind`, `notification_id` and `group_id`, plus `message_id` on a reaction or mention, and never `event_id`.

**Realtime:** `group_messages`, `group_message_reactions`, `headcounts`, `headcount_answers`, `chat_polls` and `chat_poll_votes`. Inserts and updates (closes, changed answers, swapped reactions) arrive under the read policy, so filter them by `group_id` (or by `event_id` for an event chat's `chat_polls` and `chat_poll_votes`). A delete arrives at every listener with only the row's `id` and can't be filtered: read the chat or the card again on any delete.

**Files outside Part A's own:** `lib/l10n/app_en.arb` and the two files in `lib/l10n/generated/`, which only gained the six push words.

## Known bugs and rough edges

- On a 1.5 phone in an event chat with a poll: reactions on the poll line arrive for a message the phone doesn't show, and a text reply to the poll quotes a row the phone left out. Both should show as "Message hidden" or be ignored, but no phone has checked it yet. See the phone steps.
- The generated l10n files were written by hand. The first `flutter test` on GitHub writes them again; check there is no difference.
- `chat_summary` (the event chat's) still leaves out a grey line with no `actor_id`. Every grey line in an event chat has one, so nothing shows it.

## Done-when checks

- **4 (server)**: passed. `crew_chat_test.sql` and `headcounts_and_polls_test.sql` read every new table as a member, someone who left, someone outside, the blocker, the person blocked and someone signed out. The blocker never reads the blocked person's messages, reactions, answers, votes, polls or headcounts.
- **5**: passed. `clear_old_group_chats` deletes a 366-day message and keeps a 364-day one, with its reactions. Year-old headcount and poll cards take their answers and votes, and the event made from the headcount stays, with its Going marks. The pg_cron job is checked.
- **7 (server)**: passed. The 3- and 4-argument `register_device` calls are tested. `versions_test.ts` and `send_pending_test.ts` show that a 1.5 phone gets no crew, headcount or poll push but still gets the event chat's other messages. An event chat with a poll holds only `text` and `system` rows.
- **10**: passed. A second `headcount_to_event` from another person is refused with RD065 and makes no second event. A retry from the same phone returns the same event.
- **12 (server)**: passed. Only whoever asked can close a headcount or poll (RD068). Closing again changes nothing, and a closed card refuses answers, votes and Make it an event (RD067).
- **13**: passed. All 8 tables have row-level security, select-only grants and no grants for anon, and every direct write from the phone is refused. Sending, asking, answering, voting and reacting each hit their rate limit.

## Phone steps

1. On a phone still on 1.5, sign in as Sam and open Friendsgiving's chat. On a 1.6 phone, sign in as Jordan, start a poll in the same chat, react to it and reply to it. On the 1.5 phone the chat still opens, sends and receives, with no poll shown and no error.
2. With the 1.5 phone and a 1.6 phone both signed in as the same person, have a friend write in the crew chat. Only the 1.6 phone gets the push.

## Checks

- `supabase db reset`, then `supabase test db`: 88 files, 3,866 tests, all passed. `crew_chat_test.sql` has 131, `headcounts_and_polls_test.sql` 152. With the audit fixes: 89 files, 3,903 tests, all passed; `chat_2_audit_fixes_test.sql` has 37.
- `supabase db lint`: no schema errors. `supabase db advisors --type security --fail-on error`: no issues.
- `deno test` in `supabase/functions/send-push`: 125 passed.
- `python3 scripts/check_all.py`: clean. `python3 scripts/selftest.py`: 128 of 128 passed.
- Flutter wasn't run, per Caleb's rule that the full Flutter suites run on GitHub.
