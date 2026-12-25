# Search piece 1 · Part A · Search on the server

Built Dec 25, 2026 on `search-1/server`, pull request 164 into `dev`. From `docs/sprints/limits-search-plan.md` (approved by Caleb on Dec 25, 2026), piece `search-1`, Part A. Cut from `dev` at `fdd4fd2`.

The close folds this note into `docs/sprints/search-1.md`.

## What was built

The server half of `search-1`'s Builds 2 to 5. No screen: Part A has no boards.

- **The first commit:** the approved plan, unchanged, as `docs/sprints/limits-search-plan.md`. It holds two pieces, `limits-1` and `search-1`; only `search-1` Part A is built here.
- **Migration** `supabase/migrations/20261225214500_search.sql` (its header lists everything):
  - **`search_group(group_id, query)`**, the one search. It answers one group at a time (Decided 2) with one object: `events`, `messages`, `places` and `more`.
    - **Build 2, events:** the group's events whose name, place name or address has the words.
    - **Build 2, messages:** text messages in the crew chat and in the group's event chats that still exist.
    - **Build 2, places:** the place names and addresses the group's events have used, each once.
    - **Build 3:** each list is newest first, and a message says its chat (`crew` or `event`), its event and its own id, which is what Part B needs to open the chat at that message.
    - **Build 4:** it only finds what the caller could already open (see "How it keeps to what you can open" below).
    - **Build 5:** it never asks whether the group has Rounds+. It searches what is there.
  - **The search index:** one GIN index on each chat's text messages (`group_messages_search_idx`, `event_messages_search_idx`), holding the chat's id together with the message's words.
  - **`app_config`:** `search_results_max_count` (20) and `search_query_max_length` (100).
- **Tests:** `supabase/tests/search_test.sql`, 70 tests, as each of the seven test people and signed out.
- **Names:** `search_group` in `docs/names.json`, and in `crew_access_test.sql`'s list of functions that run as their owner.

### How it keeps to what you can open

`search_group` runs as its owner, because a text match can't use an index under row-level security. So it asks the read policies' own questions itself:

| What | The rule | Where the policies ask it |
| --- | --- | --- |
| The group | `is_group_member(group_id)`, or RD006 | every group policy |
| Events | `my_event_ids()`, cut to this group, so a circle's events only for its people | "Members read their group's events" |
| Event chats | messages of those events only | the event chat's read policy |
| Blocks | no message from someone the caller blocked | both chats' read policies |
| Places | only from events the caller reaches | they are event columns |

Two rules go further than the policies: a message the caller reported isn't found (the chat shows it without its words), and a one-off is never found (it has no group).

`search_test.sql` checks, for wide searches as every person in both groups, that each result is a row that person can read straight from the tables through the policies (tests 55 to 61 and 66).

## What was left out, and why

- **The spec's `app_config` row** doesn't have the two new keys. `docs/spec/` is read-only, and this plan's approval doesn't mention a spec change, as the Birthday plans' did. It needs Caleb's yes, then one small commit.
- **The phone's side:** no repository, model or fake. The plan gives Part A the server only; Part B owns `lib/`.
- **Seeds:** `supabase/seeds/cases.sql` is unchanged. The test people's cases already have events, chats and places to find.

## Schema changes

`20261225214500_search.sql`:

- **No new table, no changed policy.**
- **New extension** `btree_gin`, in the `extensions` schema. It comes with Postgres and is on Supabase's list; it lets a GIN index hold a plain id beside the words.
- **New indexes** `group_messages_search_idx` on `(group_id, words of body)` and `event_messages_search_idx` on `(event_id, words of body)`, both only for `kind = 'text'`.
- **New server function** `search_group(uuid, text) returns jsonb`: signed-in people may call it, nobody else.
- **`app_config`:** `search_results_max_count` and `search_query_max_length`, and the table's comment.
- **A second, small migration** `20261225214600_search_settings_listed.sql`: only puts the pass's `plus_slots` and `plus_test_switch` back in `app_config`'s comment (decision A14). No table, policy, function or value changes.
- **Errors:** no new code. RD001 `not_signed_in` and RD006 `not_a_member`, both used before. (`plus-1`'s server part takes RD094 to RD096; the next free after it is RD097.)

## Decisions made along the way

All defaults, waiting on Caleb, unless they say otherwise.

- **A1. The name and shape.** `search_group(group_id, query)` returns one object rather than rows, because the three lists have different columns.
- **A2. How words match.** Every word of the query must be there, in any order, and each is matched from its start, so "tac" finds "tacos" while it is typed. Capitals don't matter. Nothing is stemmed and no small word is dropped (Postgres's `simple` configuration), so names and places are found as written. Not handled: accents ("cafe" doesn't find "café"), a word's middle or end, typos, and emoji.
- **A3. What is searched.** An event's name, place name and address, not its note. Text messages only: not grey system lines, and not the question of a Who's free or a chat poll, which live in their own tables.
- **A4. One-offs aren't searched.** A one-off has no group and search is one group at a time (Decided 2). A guest on a group's event, who isn't in the group, can't search the group either.
- **A5. A cancelled event is found** by its name or place, with its `status`, since it can still be opened. Its place doesn't count as a place the group has used. An open date poll is found too, with `status` `polling`.
- **A6. A place** is a place name and address together, whatever their capitals, as last written, with how many events used it and its newest event. No new table (the places plan's Decided 2 says the same).
- **A7. A message you reported isn't found.**
- **A8. The limits.** Each list holds at most 20, the newest, and `more` says which lists had more. There is no "next page" yet: the boards will say whether one is needed. A query over 100 characters is cut, not refused. An empty query, or one with only signs or emoji, finds nothing and isn't an error.
- **A9. No rate limit.** It is a read, like the chat's own reads, and each call is bounded by the limits above.
- **A10. The index holds the chat's id with the words** (`btree_gin`). An index on the words alone would be read across every group for a common word; this one reads one chat's entries. Events have no index of their own: a group's events are a few hundred rows at most, found through `events_group_id_idx`.
- **A11. The search query is run with `execute`,** so it is planned for each call's words. Without it, from the sixth search on a connection Postgres switched to a plan that reads the whole chat: about a second on a year of chat, against 15 to 65 milliseconds. A setting on the function (`plan_cache_mode`) would do the same, but three existing tests require every owner-run function to have exactly one setting, its `search_path`, and a test isn't weakened.
- **A12. A message gives `user_id`, not a name.** Part B words the sender the way the chat does.
- **A13. The plan's file name.** Committed as `docs/sprints/limits-search-plan.md`, as the coordinator asked, since one plan holds both pieces. See "For the other parts".
- **A14. Two migrations, not one.** The pass's part (PR 165, migration `20261225210000`) merged into `dev` first and adds its two keys to `app_config`'s comment. The search migration, which runs after it, writes that comment out in full and so dropped them. A committed migration isn't edited, and the search migration is already dated after the pass's, so it stays as it is and a second migration, `20261225214600_search_settings_listed.sql`, adds the pass's words back the way the pass's own migration does. `search_test.sql` test 8 checks the comment names both pairs. Not a default: forced by the merge order.

## Names added or changed

Server function `search_group`. In `docs/names.json`.

## For the other parts

- **Part B (the screen):** call `search_group(group_id, query)` through a repository of its own.
  - It returns `{"events": [...], "messages": [...], "places": [...], "more": {"events": bool, "messages": bool, "places": bool}}`.
  - An event: `id`, `title`, `status` (`scheduled`, `polling` or `cancelled`), `starts_at`, `starts_on`, `place_name`, `address`, `circle_id`.
  - A message: `id`, `chat` (`crew` or `event`), `event_id` and `event_title` (null in the crew chat), `user_id`, `body` (whole, up to 1,000 characters), `created_at`.
  - A place: `place_name`, `address`, `event_count`, `last_event_id`, `last_starts_at`, `last_starts_on`.
  - Errors: RD001, RD006. Limits to show or hold to: `search_results_max_count` and `search_query_max_length` in `app_config`.
  - Highlighting the matched words is the phone's: the server returns the whole text.
  - If the boards need more than 20 of a list, that is a new migration replacing `search_group`.
- **`/sprint search-1 B` and the close look for `docs/sprints/search-1-plan.md`.** The plan is `docs/sprints/limits-search-plan.md`. Hand the path to the thread. The hook that guards a committed plan (`.claude/hooks/pre_edit.py`) matches names like `chat-1-plan.md`, so it doesn't guard this file: don't edit it.
- **`limits-1` Part A:** when a lapsed group's crew chat older than a year "locks", `search_group` must stop finding those messages. It reads `group_messages` directly, so the lock has to be added to its crew chat branch, or search will show what the chat hides.
- **`photos-2`:** the event chat's month for Rounds+ needs nothing here. Search finds whatever messages still exist.
- **`places-1` Part A (recent places):** `search_group`'s places are built the same way the places plan describes (from the group's events the caller reaches, a cancelled event left out). It needs words to search for, so it isn't the Where sheet's "recent places" read.
- **`plus-1` Part A** (branch `plus-1/server`, migration `20261225210000`) also changes `crew_access_test.sql`'s list, `app_config`'s comment and the end of `docs/names.json`'s function list. The pass merged first (PR 165). Search then brought `dev` in and kept both in the two lists. The comment needed more than that: the search migration writes `app_config`'s comment out in full, which dropped the pass's two keys from it, and a committed migration isn't edited, so `20261225214600_search_settings_listed.sql` puts them back (decision A14).
- **The close:** run the whole access audit again once Part B is in, and time a search on staging.

## Known bugs and rough edges

- "cafe" doesn't find "café" (A2).
- Search doesn't find a Who's free question or a chat poll's question (A3).
- The spec's `app_config` row is behind by two keys (left out, above).

## Done-when checks

From the plan's `search-1` "Done when":

- **"A word typed finds matching events, messages and places within a second on a group with a year of history."** Server side passed, by hand, not in a test that runs: on a scratch Postgres 16 with 50 groups (530,000 crew messages, 104,000 event chat messages, 5,200 events), a group with 40,000 crew messages, 300 events and 6,000 event chat messages answered in 15 to 65 milliseconds, the same after many searches on one connection. The phone's side is Part B's.
- **"A person never gets a result from a circle or event they aren't in (RLS audit)."** Passed: `search_test.sql` tests 10 to 39 and 56 to 70, and the access audit below.
- **"A message result lands on the right message."** Part B. The server gives the message's `id`, its `chat` and its `event_id` (tests 28 and 29).
- **"Screens match their boards."** Part B.

## Phone steps

None. Part A has nothing to tap.

## Checks

- `python3 scripts/check_all.py`: clean.
- Database tests: 108 of 108 files pass (5,066 tests, with the pass's part merged in) on a scratch Postgres 16 built from every migration (`/mnt/project-files/tools/scratch-db/rundb.sh`). CI runs them on the real local stack, with `supabase db lint` and the security advisors, which can't run in a cloud thread.
- `flutter analyze` and `flutter test`: not run. No Dart file changed.
- Access audit (`rls-auditor`, scoped to this migration): no leak found. As each of the seven people, in both groups, it ran 35 searches in each of a dozen states (the test's own, then someone dropped from a circle, a deleted circle, a removed member, a deleted account, blocks both ways, a cancelled event, birthday plans opened) and read every result back through the policies as the caller; it also tried a caller's temp schema and 18 hostile queries. Not tested: Secret Santa with a draw made (the function reads no Secret Santa table), a member who also holds a guest row on a circle event they aren't in (search and the policy use the same `my_event_ids()`), and the real Supabase stack.
