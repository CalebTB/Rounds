# Notifications piece 1 · Part A · What always gets through

Built Dec 16, 2026 on `notify-1/always-list`, pull request into `dev` (number in the pull request). From `docs/sprints/notify-1-plan.md`, Part A, its only part.

The close folds this note into `docs/sprints/notify-1.md`.

## What was built

1. **One rule, in one place, in `send-push`** (Builds 1). `send_pending.ts` checks every claimed row in the plan's order: still reaching it (group or one-off, and the plan's circle), then the always list, then the group's or one-off's mute, nudges turned down and the Settings switch. The list is `supabase/functions/send-push/always.ts`: one entry per kind, so a later always item is one line. It exports `isAlways(row, answers)` for `notify-2` and `notify-3`, and `needsAnswer(row)`.
2. **A mention always gets through** (Builds 2): `chat_mention` is on the list, so it passes the group's mute (event chat and crew chat), the one-off's (host and claimed guest) and the Chat messages switch. The chat's own mute never held it.
3. **A change or cancel gets through to people who are coming** (Builds 3): `event_changed` and `event_cancelled` are on the list when the person's answer in `rsvps` is going or maybe as the batch is sent. `PushStore.answers(eventIds, userIds)` reads it, only for a batch with a change or cancel in it.
4. **The database stops holding them back** (Builds 4): migration `20261216070000_always_pushes.sql` redefines `notify_people`. A one-off's mute no longer writes a `chat_mention`, `event_changed` or `event_cancelled` row already pushed. Copied from the latest definition (`20261213233320_chat_2_audit_fixes.sql`, checked equal to the live function on a scratch database), with only the born-pushed `case` and the mention limit changed.
5. **The mention limit** (Builds 5): a mention that reaches someone only through the always list (muted chat, crew chat, group or one-off, or Chat messages off) is written already pushed when the same sender mentioned them in the same chat in the last `mention_breakthrough_minutes` (10, in `app_config`), counted from the last mention, pushed or not. The message still counts in their chat's unread row.
6. **Honest words on the mute rows** (Builds 6): `manageMuteDetail` is "From {groupName}, only mentions and changes to plans you’re going to. It all shows in the bell." and `oneOffMuteDetail` is "Only mentions, and changes if you’re going. It all shows in the bell." Layout unchanged.
7. **Docs** (Builds 7): `send-push`'s README, the top comments of `send_pending.ts`, `membership.ts` and `prefs.ts`, `notify_people`'s comments, the `app_config` table comment and the spec's `app_config` row (Caleb's edit, approved with the plan).

## What was left out, and why

Everything on the plan's "Not yet" line. No new screens, boards, motions, tables, server functions, push kinds or error codes, so `docs/names.json` doesn't change.

## Schema changes

`20261216070000_always_pushes.sql`: `notify_people(uuid[], text, uuid, uuid, jsonb, uuid)` redefined (same signature, grants kept), with its comment; `app_config` gains `mention_breakthrough_minutes` = 10, and its table comment names it.

## Decisions made along the way

A1. The one-off's Mute row is in Your profile inside the one-off (`OneOffSettingsThis`), as the plan says; its string's description still names V2OneOffSettings. Default.
A2. The words (Builds 6) say "going" for brevity; Maybe counts too (Decided 3). Default, waiting on Caleb: "Going or Maybe" is one word change if he wants it said.
A3. The mention limit's "same chat" is the event (event chat) or the group with no event (crew chat), and "the last mention" is the newest `chat_mention` row from that sender to that person. Default.
A4. If `mention_breakthrough_minutes` is missing from `app_config`, a mention raises, as `made_line_window_minutes` does. The migration sets it. Default.
A5. The sending tests' in-memory database moved from `send_pending_test.ts` into a new `send_pending_fakes.ts`, so the new `send_pending_always_test.ts` shares it without registering the old tests twice. Inside `send-push/`, which the part owns. Default.
A6. A new widget test, `test/features/one_offs/one_off_mute_sizes_test.dart`, holds the one-off's Mute row on the smallest and largest phone at the largest text (Done when 9). Manage group's row was already covered by `your_groups_sizes_test.dart`. Default.
A7. The `app_config` table comment gains only the new key. Default.

## Names added or changed

None in `docs/names.json` (an `app_config` key isn't listed there).

## For the other parts

`notify-2` and `notify-3` call `isAlways(row, answers)` before their switches and levels. The close runs `/rls-audit` and the reviewer pass.

## Known bugs and rough edges

- Already there before this part: the `app_config` table comment doesn't name `split_offer_days`, `poll_choices_max_count`, `rate_answers_max_count` or `made_line_window_minutes`.
- Already there before this part: on the smallest phone at the largest text, a one-off's own row in Your profile breaks "housewarming" inside the word (Maya’s housewarming). The new sizes test checks only the Mute row.

## Done-when checks

1. Passed: `send_pending_always_test.ts` (event chat and crew chat through a muted group); `always_pushes_test.sql` (both rows handed to send-push).
2. Passed: `send_pending_always_test.ts` (host and claimed guest muted); `always_pushes_test.sql` (no longer written already pushed).
3. Passed: `send_pending_always_test.ts` (Chat messages off); `always_pushes_test.sql` (muted chat and switch off both handed over, then limited).
4. Passed: `always_pushes_test.sql`: held inside 10 minutes in the event chat and the crew chat, per sender, per chat, from the last mention, released after; someone who muted nothing gets both.
5. Passed: `send_pending_always_test.ts` (Going and Maybe through a muted group, Going through a muted one-off as host and guest); `always_pushes_test.sql` (the one-off's change and cancel handed to send-push).
6. Passed: `send_pending_always_test.ts` (muted: Can't and no answer get nothing, the answer read at send; unmuted: pushed).
7. Passed: `send_pending_always_test.ts` (eleven other kinds push unmuted and send nothing muted); `always_pushes_test.sql` (another kind about a muted one-off is still written already pushed).
8. Passed: `send_pending_always_test.ts` (left the group, outside the circle, a crew mention skips a 1.5 phone); `always_pushes_test.sql` (a blocked sender's mention writes nothing).
9. Passed: both rows at the largest text on the smallest and largest phone (`your_groups_sizes_test.dart`, `one_off_mute_sizes_test.dart`); 14 goldens changed, listed in the pull request under "Look changes".
10. Passed locally (below); GitHub CI on the pull request.

## Phone steps

For the close's `docs/sprints/notify-1-phone-steps.md`, on two phones against staging:

1. Phone A mutes a group. Phone B mentions A in one of its event chats, then in its crew chat. A gets both pushes.
2. Phone A switches Chat messages off in Settings. B mentions A. A gets the push; B's plain messages don't push.
3. A mutes a one-off they joined as a guest. Its host mentions A. A gets the push.
4. In a muted group, A answers Going. The host changes the time, then cancels. A gets both pushes.
5. In a muted group, A answers Can't. The host changes the time. No push; the bell has the row.
6. Through a mute, B mentions A twice within a minute. A gets one push; the second message shows in the chat's bell row. Ten minutes later B mentions A again: a push.
7. Group settings and a one-off's Your profile: the Mute lines read the new words.

## Checks

- `deno test supabase/functions/send-push/`: 151 passed.
- Database tests on a scratch Postgres 16 (`/mnt/project-files/tools/scratch-db/rundb.sh`): 97 of 97 files pass, `always_pushes_test.sql` 27 of 27. Against `dev` without the migration, 12 of its 27 fail, as they should.
- `flutter test test/board_shots/board_shots_test.dart`: 14 Manage goldens changed with the words and were made again with `--update-goldens`; the other 350 pass.
- `flutter test test/features/one_offs/one_off_mute_sizes_test.dart test/features/your_groups/ test/features/one_offs/one_off_tabs_test.dart`: pass.
- `flutter analyze`: no issues. `python3 scripts/check_all.py`: clean.
