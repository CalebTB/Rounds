# Chat piece 4 · Part A · Server

Built Dec 15, 2026 on `chat-4/server`, from the approved `chat-4-plan.md`, Part A, and `chat-4-6-together.md` (both approved by Caleb on Dec 14, 2026; Part G's thread commits them to `docs/sprints/`). The branch was cut from `dev` at `e8e2c6a`, not from PR 96: this part uses nothing of money-1's (see A5). The piece's join merges it onto `chat-4/actions` and opens the one pull request into `dev`, so this part has no pull request of its own.

The close folds this note into `docs/sprints/chat-4.md`.

## What was built

The server half of Builds lines 3 to 10, and Done when lines 9 and 10 on the server.

- **Migration** `supabase/migrations/20261215051500_chat_made_from_message.sql`:
  - `bring_from_message(message_id uuid, label text, bring_it boolean default false) returns uuid`. Adds the item to the bring list of the event whose chat the message is in, as `add_slot` does: the same people, the same trimming and limits. Returns the item's id. With `bring_it`, it claims the item for the caller and gives up the caller's current claim on that event. Then it writes the grey line. All of this happens in one call, so a swap is never half done.
  - `mark_made_from_message(message_id uuid, made_kind text, made_id uuid) returns uuid`. Writes the grey line for something the phone has just made, and returns the line's id. `made_kind` is one of these:
    - `event`: made by `create_event`, with no date poll days.
    - `poll`: made by `create_poll`. A date poll is an event with date poll days.
    - `cost`: made by `add_expense`, with the caller paying. Only from the caller's own message, and only on the chat's event.

    Whatever it is, the caller made it (`creator_id`, or `payer_id` for a cost) within `made_line_window_minutes`. An event or poll is in the chat's group: a one-off for a one-off's chat. It has no line yet.
  - The line goes in the source message's own chat, `event_messages` or `group_messages`. It is a `system` row with no `user_id` and an empty body, and `data` holds exactly `{line, actor_id, actor_name, source_id, made_id}`:
    - `line` is `bring_added`, `cost_split`, `event_made` or `poll_started`.
    - `made_id` is the slot, the expense or the event. It is never a title, a label or an amount.
    - Check constraints on both tables (`*_made_line_known`) allow no other key.
    - Unique indexes (`*_one_made_line`, on `data->>'made_id'`) allow one line per thing made in each table. The function also checks across both tables under an advisory lock on the thing made.
  - The `event_messages` read policy also hides a made line whose maker the reader blocked, as the crew chat already hides any grey line by someone the reader blocked (chat-2 audit). Every other row reads as before.
  - `app_config.made_line_window_minutes` = 10.
  - Internal helpers, revoked from the phone:
    - `chat_made_source` finds the source message and does every check on it.
    - `chat_made_line_data` builds the line's data.
- **Tests:** `supabase/tests/chat_made_from_message_test.sql` (84 checks). `supabase/tests/crew_access_test.sql` gains the four new security-definer functions in its exact list.

## What was left out, and why

- No phone code. Parts B and C build against G's fakes until the join.
- No rate-limit kind. Each line needs a new thing the caller made, and making it is already limited (events, costs), or capped (`slots_max_per_event`), as `add_slot` is today. PR 90 therefore has nothing of this part's to keep.
- No change to any existing server function. `add_slot`, `claim_slot`, `create_event`, `create_poll` and `add_expense` are untouched, so 1.5 phones and PR 96 are unaffected.

## Schema changes

| Migration | Adds | Changes |
| --- | --- | --- |
| `20261215051500_chat_made_from_message.sql` | Functions `bring_from_message`, `mark_made_from_message`, `chat_made_source` (internal), `chat_made_line_data` (internal). Constraints `event_messages_made_line_known`, `group_messages_made_line_known`. Indexes `event_messages_one_made_line`, `group_messages_one_made_line`. Config `made_line_window_minutes` (10) | The `event_messages` read policy ("Members read their group's chats, less the people they blocked") also hides a made line by someone the reader blocked. The comments on `event_messages.data` and `group_messages.data` |

No new table.

### Errors

| Code | Name | Raised by | When |
| --- | --- | --- | --- |
| RD072 | message_not_found | both | no such message in either chat; the caller can't read its chat; or the caller and its writer blocked one another, either way. A deleted message is simply gone |
| RD073 | not_a_message | both | the message is a grey line or a card |
| RD074 | no_event_here | both | a bring item or a cost from a crew chat message; an event or date poll in another group than the chat's (a group event from a one-off's chat, or a one-off from a group chat) |
| RD075 | not_your_message | `mark_made_from_message` | a cost from someone else's message |
| RD076 | made_not_found | `mark_made_from_message` | nothing of that kind with that id made by the caller within the window (an event passed as a poll, or the other way round, counts as nothing); a cost on another event than the chat's; or no `made_id` |
| RD077 | already_marked | `mark_made_from_message` | the thing already has its line. The outbox takes this as done |

Reused: RD001 not_signed_in, RD015 event_cancelled, RD039 bring_list_off, RD044 too_many_slots, 23514 a bad label, 22023 a `made_kind` that isn't `event`, `poll` or `cost` (or is null). The phone only gets 42501 when signed out: anon can't run either function. RD078 and RD079 stay free. With chat-5's RD080 to RD084, the next free code is **RD085**.

Order of the checks:
- `bring_from_message`: RD001, RD072, RD073, RD074, RD015, RD039, 23514, RD044.
- `mark_made_from_message`: RD001, 22023, RD072, RD073, RD015, then for a cost RD074 and RD075, then RD076, then for an event or poll RD074, then RD077.

## Decisions made along the way

All are defaults, waiting on Caleb.

- **A1.** The line keeps `actor_id` and `actor_name`, as every other grey line does, so phones can say "Dana split …". This was agreed with Part G on Dec 15. It is the maker's name, not the thing's, so the plan's "no name or amount" still holds for what was made.
- **A2.** A made line in an event chat by someone the reader blocked is hidden. The crew chat already hid it (chat-2 audit). Without this the line would hang under nothing, because its source message is hidden too. Only the four made lines are affected; plan-change lines and poll lines read as before.
- **A3.** "Made by the caller" means `events.creator_id` for an event or poll, and `expenses.payer_id` for a cost (`add_expense` always makes the caller the payer). "Lately" is `made_line_window_minutes` (10, in `app_config`) against the row's `created_at`.
- **A4.** In a one-off's chat, Make an event may only mark a one-off (both have no group). Start a date poll from a one-off's chat gets RD074, because a date poll always has a group.
- **A5.** Cut from `dev`, not PR 96. PR 96 changes `create_event`, `update_event` and adds the split offer, but nothing this part reads: `expenses`, `add_expense`, `slots`, the date poll tables and both chats are as on `dev`. The migration's timestamp (`20261215051500`) comes after PR 96's (`20261215010000`), so the order holds whichever merges first.

## Names added or changed

Added to `docs/names.json` (`server_functions`): `chat_made_source`, `chat_made_line_data`, `bring_from_message`, `mark_made_from_message`.

## For the other parts

- **Part G, B, C:** the functions match G's agreed names exactly (signatures, returns, the line's data, RD072 to RD077). The check order above is what the phone sees when more than one thing is wrong.
- **Part B:** after `bring_from_message` the line is already written, so B calls nothing else. The caller's old claim is released in the same call.
- **Part C:** call `mark_made_from_message` right after `create_event`, `create_poll` or money-1's split returns, with the made id. Retry it from the outbox. On RD077, treat it as done. An RD076 after 10 minutes means the line is lost, but what was made stays.
- **Part 5A / 5B:** a line's `made_id` is the event's id for `event_made` and `poll_started`, ready for `chat_card_events`.
- **The join:** `docs/names.json` and `supabase/tests/crew_access_test.sql` both conflict with PR 96, because both add to the same lists. Keep both sides. Keep the security-definer list in `crew_access_test.sql` sorted by name, and its description gains both "money-1's …" and "chat-4's …".

## Known bugs and rough edges

- A made line stays when what it names is removed: a bring item deleted, or a cost deleted. The phone shows it with no link, as for someone who can't see the thing. Piece 5 handles gone things on cards.
- A crew chat line for a circle's event shows the group "Sam made an event" with no name. That is as the plan says (Done when 9), and it is unlike `headcount_to_event`, which writes nothing in the crew chat for a circle event.

## Done-when checks

- **Line 9:** passed in `chat_made_from_message_test.sql`, as the test people. Each case is refused:
  - a message from a chat the caller can't read: Riley, Casey, and Sam on a circle chat
  - a deleted message
  - a message whose writer the caller blocked, or who blocked the caller (Alex and Morgan)
  - Split it on someone else's message
  - a line for a thing the caller didn't make, made elsewhere (another group, another event), or made over 10 minutes ago
  - a second line for the same thing
  - a direct insert or update of a line from the phone, and the internal helpers

  Sam, outside the circle, reads the crew line for the Planners' picnic but can't read the event, and the line carries no title. Signed out reads nothing.
- **Line 10 (server):** passed. No existing function changed. The test checks that `add_slot` still works, and that the old calls write no line. A 1.5 phone leaves out a system row it doesn't know (`ChatLine.fromData` on `v1.5.1` returns null for an unknown `data.change`); its phone check is for the close.

## Phone steps

None for this part alone. Lines 7 and 10 need B and C; the close's phone steps carry them.

## Checks

Run locally on Dec 15 against a fresh `supabase db reset`:
- `supabase test db`: 90 files, 3,987 tests, all pass.
- `scripts/seed_cases.sh --check`: pass.
- `supabase db lint --fail-on error`: no schema errors.
- `supabase db advisors --type security`: no issues.
- `python3 scripts/check_all.py`: clean.
- `/rls-audit` (the `rls-auditor`), scoped to this migration: no failures. The two-session race was checked by reading the code, not run live.

`flutter analyze` and `flutter test` were not run: this part changes no Dart, and CI runs them.
