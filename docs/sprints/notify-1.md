# Notifications piece 1 · What always gets through

Dates: Dec 16, 2026. Status: built and merged into `dev`; waiting on Caleb's phone steps. A piece has no sprint tag: it ships in the next release once Caleb has checked it on phones.

Plan: `docs/sprints/notify-1-plan.md`, approved by Caleb on Dec 16, 2026 ("sounds good", 12:28 AM Central), with its Decided list. One part, built on `notify-1/always-list` and merged in [PR 111](https://github.com/CalebTB/Rounds/pull/111) (Dec 16). Part note: [`notify-1-part-a.md`](notify-1-part-a.md). The close is on `notify-1/close`. Phone steps: [`notify-1-phone-steps.md`](notify-1-phone-steps.md).

**For the next release's notes:** "Muted a group or a plan? Mentions, and changes to plans you're going to, now still reach you."

## What was built

Part A, Builds 1 to 7 (no new screens or boards):

- **One rule in `send-push`** (`send_pending.ts`): still reaching the row (group or one-off, and the plan's circle), then the always list (`always.ts`), then the group's or one-off's mute, nudges turned down and the Settings switch. The crew chat's app version gate applies after, whatever the rule said.
- **The always list:** a mention (`chat_mention`, event chat and crew chat); a change or cancel (`event_changed`, `event_cancelled`) of a plan the person said Going or Maybe to, read from `rsvps` as the push is sent. Can't or no answer keeps the usual rule. `isAlways(row, answers)` is there for `notify-2` and `notify-3`.
- **The database hands them over:** a one-off's mute no longer writes a mention, change or cancel already pushed.
- **The mention limit:** a mention that only breaks through a mute or switch is held (written already pushed) when the same sender mentioned the same person in the same chat in the last `mention_breakthrough_minutes` (10). Someone who muted nothing gets every mention.
- **Words:** Manage group's Mute line, "From {groupName}, only mentions and changes to plans you’re going to. It all shows in the bell." (V2ManageMute, shipped: its goldens were remade); a one-off's, in Your profile, "Only mentions, and changes if you’re going. It all shows in the bell."
- **Docs:** `send-push`'s README and comments, `notify_people`'s comments, the `app_config` table comment and the spec's `app_config` row (Caleb's edit, approved with the plan).

## What was left out, and why

Everything on the plan's "Not yet" line: the new Settings switches (`notify-2`), levels for groups, one-offs and chats (`notify-3`), Android categories (`notify-4`), iOS Time Sensitive, a mention of everyone, folding the Nudges switch into a level, merging a host's quick edits, quiet hours and new words on Allow notifications.

## Schema changes

`20261216070000_always_pushes.sql`: `notify_people(uuid[], text, uuid, uuid, jsonb, uuid)` redefined (copied from `20261213233320_chat_2_audit_fixes.sql`, only the born-pushed `case` and the limit changed; grants kept); `app_config` gains `mention_breakthrough_minutes` = 10.

## Decisions made along the way

From the part note. Caleb approved all of them on Dec 16, 5:22 PM Central ("approved"):

- A1. The one-off's Mute row is in Your profile inside the one-off (`OneOffSettingsThis`).
- A2. The words say "going" for brevity; Maybe counts too. "Going or Maybe" is one string change.
- A3. "Same chat" is the event (event chat) or the group with no event (crew chat); "the last mention" is the newest `chat_mention` row from that sender to that person.
- A4. A missing `mention_breakthrough_minutes` makes a mention fail, as `made_line_window_minutes` does.
- A5. The sending tests' in-memory database moved into `send_pending_fakes.ts`.
- A6. A new sizes test for the one-off's Mute row (`one_off_mute_sizes_test.dart`).
- A7. The `app_config` table comment gains only the new key.
- Close: `manage_mute_row.dart`'s doc comment quoted the old words; it now names `manageMuteDetail` (the review's should-fix).

## Names added or changed

None in `docs/names.json`.

## Known bugs and rough edges

- Already there before: the `app_config` table comment doesn't name `split_offer_days`, `poll_choices_max_count`, `rate_answers_max_count` or `made_line_window_minutes`.
- Already there before: on the smallest phone at the largest text, a one-off's own row in Your profile breaks "housewarming" inside the word.
- Settings' Chat messages line, "New messages in an event’s chat.", doesn't say a mention still comes with it off. Not in this piece's two strings; `notify-2` rewords Settings.

## Done-when checks

1. Passed: `send_pending_always_test.ts` and `always_pushes_test.sql`. Phone step 1.
2. Passed: the same two files. Phone step 2.
3. Passed: the same two files. Phone step 3.
4. Passed: `always_pushes_test.sql` (held at 9 minutes, from the last mention, released after 10, per sender, per chat; nothing held for someone who muted nothing). Phone step 4.
5. Passed: the same two files. Phone step 5.
6. Passed: `send_pending_always_test.ts` (the answer read at send). Phone step 6.
7. Passed: `send_pending_always_test.ts` (eleven other kinds), `always_pushes_test.sql` (a muted one-off's other kinds still written already pushed). Phone step 7.
8. Passed: `send_pending_always_test.ts` (left, outside the circle, 1.5 phone), `always_pushes_test.sql` (a block). Phone step 8.
9. Passed: `your_groups_sizes_test.dart` and `one_off_mute_sizes_test.dart` on the smallest and largest phone at the largest text; the 14 changed goldens are under "Look changes" in PR 111. Phone step 9.
10. Passed: `deno test` (151), the database tests (97 of 97 files on a scratch Postgres), `check_all`, and GitHub CI green on PR 111.

The close also ran `/rls-audit` (no failures: `notify_people` stays owner-only with a pinned `search_path` and returns only a count; `app_config` stays read-only to the phone) and a `reviewer` pass against the plan (no must-fix; one should-fix, fixed above).

## Where the next piece picks up

1. Caleb's phone steps, `notify-1-phone-steps.md`, on staging.
2. `notify-2` (Settings switches) needs its boards and the deep dive's open questions answered before a plan.
3. V2ManageMute's screenshot on the "Rounds · Crew" canvas, through `/board-shots` on the Mac, once the next release ships.
