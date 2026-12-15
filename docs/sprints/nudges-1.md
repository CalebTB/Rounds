# Nudges piece 1 · Nudges

Dates: Dec 15, 2026. Status: built and merged into `dev`; waiting on Caleb's phone steps. A piece has no sprint tag: it ships in the next release once Caleb has checked it on phones.

Plan: `docs/sprints/nudges-1-plan.md`, approved by Caleb on Dec 14, 2026, with two changes he approved that night ("Approve all, with Nudges changes", `chat-4-6-together.md`): `nudge_all` takes which lists to nudge, and Parts B and C run side by side. Parts A and B were built on `nudges-1/who-hasnt`, Part C on `nudges-1/auto-nudges` and merged onto it, and the piece merged in one pull request, [PR 99](https://github.com/CalebTB/Rounds/pull/99) (Dec 15, 9:43 AM Central, after Caleb's simulator walk). Part notes: [`nudges-1-part-a.md`](nudges-1-part-a.md) (schema and server), [`nudges-1-part-b.md`](nudges-1-part-b.md) (Waiting on, Who hasn't and Nudge all), [`nudges-1-part-c.md`](nudges-1-part-c.md) (automatic nudges and the Nudges switch). The close is on `nudges-1/close`. Phone steps: [`nudges-1-phone-steps.md`](nudges-1-phone-steps.md).

## What was built

**Part A · Schema and server** (Builds 2 to 8, server side).

- **Who hasn't, on the server:** `event_waiting(event_id)`, the host's three lists (`answer`, `pay` with the amount, `bring`), each person with name, picture, when last asked and when last nudged, plus `people_count`, `nudge_all_back_at` and the event's automatic choices. Anyone but the host gets RD007.
- **Nudge all:** `nudge_all(event_id, asks)`, one `event_nudge` per waiting person covering every list they're on (or only the lists in `asks`, for Chat piece 6). RD016 with when it comes back inside 24 hours of the host's last Nudge all on the event; RD017 when nobody is waiting. Someone already nudged of a kind in the last 24 hours is skipped and counted as nudged.
- **Automatic nudges:** `events.auto_nudge_answers`, `auto_nudge_payments`, `auto_nudge_bring` and `auto_nudge_every_days` (1, 2 or 7; default 2), set by `set_auto_nudges`. `send_auto_nudges(at)` runs hourly (pg_cron, `0 * * * *`) and sends at `auto_nudge_hour` (9) in the event's zone, at the host's pace per person, at most `auto_nudge_max_count` (3) times per kind per person, answers and bring only before the event starts.
- **Turning nudges down:** `memberships.nudges_off`, private like `muted`, set by `set_group_nudges_off` and read through `my_groups()`. With it on, the person still gets the `nudges` row (so the host sees Nudged), but no bell row and no push, for every nudge kind (`send_nudge` is redefined too).
- **The push:** kind `event_nudge` with its words in `supabase/functions/send-push/nudge_words.ts` (as `V2NudgePush`, never an amount), behind Chat piece 2's app-version gate. A 1.5 phone gets an answer-only nudge as `rsvp_nudge` and nothing else.

**Part B · Who hasn't** (Builds 1 to 3).

- **Waiting on** (`V2NudgeEvent`): a pill beside the faces in Who's coming, host only, on any event not cancelled, while someone is waiting (`waiting_button.dart`, placed by `whos_coming_card.dart`). It opens Who hasn't (Motion 10); a new count crossfades (Motion 13 tile 6).
- **Who hasn't** (`V2NudgeWho`): the count and its line, then No answer yet, Haven't paid and Bringing nothing yet as two-per-row tiles; an empty list is left out (`lib/features/waiting/`).
- **Nudge all** (`V2NudgeSent`, Motion 32): one call, the button gives way to Nudged today, and a tick pops on each tile in turn; Reduce Motion crossfades. A second press inside 24 hours says so.
- **The push tap and bell row:** `event_nudge` opens the event in Home; its bell row has new words (B3).

**Part C · Automatic nudges and turning them down** (Builds 4 and 7, app side of 5).

- **The Automatic nudges row and sheet** (`V2NudgeAuto`): Off or "On. Answers and payments, every 2 days at most."; the sheet's three switches and How often at most, saving as each changes (`lib/features/waiting/auto/`).
- **The Nudges switch** (`V2NudgeDown`): on Group settings under Mute this group, for owner and member (`manage_nudges_row.dart`), through `MyGroups.setNudgesOff`.

## What was left out, and why

Everything on the plan's "Not yet" line: nudges by text or email, nudging a web guest, a nudges switch in a one-off's Settings, choosing who to leave out of Nudge all, and the waiting count on chat cards (Chat piece 6, PR 102). Also the `bring` kind in the app's `nudge_kind.dart` (no screen sends a single bring nudge; the server has it), and the Waiting on pill popping in as it first appears (it is read with the page).

## Schema changes

| Migration | Adds | Changes |
| --- | --- | --- |
| `20261215014500_nudges.sql` | functions `event_waiting`, `nudge_all`, `set_auto_nudges`, `set_group_nudges_off`, `send_auto_nudges`, and the owner-only helpers `event_waiting_people`, `nudges_off_for`, `event_nudge_data`; columns `nudges.via`, `events.auto_nudge_answers`, `auto_nudge_payments`, `auto_nudge_bring`, `auto_nudge_every_days`, `memberships.nudges_off`; notification kind `event_nudge`; cron job `send_auto_nudges`; config `auto_nudge_max_count` (3), `auto_nudge_hour` (9); indexes `nudges_from_user_via_idx`, `events_auto_nudge_idx` | `nudges_kind_check` (`bring`), `notifications_kind_known`, `send_nudge`, `my_groups()` (remade with `nudges_off`, last) |
| `20261215050000_nudge_all_asks.sql` | `nudge_all(event_id uuid, asks text[] default null)` | drops the one-argument `nudge_all(uuid)`; a call with only the event still works |

**Errors:** none new; reused RD001, RD006, RD007, RD015, RD016, RD017, RD018. The next free code is still **RD071**.

The spec's `events`, `memberships`, `nudges` and `app_config` rows are updated (Caleb's edit: approving the plan said yes to it).

## Decisions made along the way

All are defaults Caleb can change, except those marked as his. Each is in its part note with the reasoning.

**Caleb's**

- **Two changes to the plan** (Dec 14, 11:00 PM Central): `nudge_all` takes an optional `asks` (A15), and Parts B and C run side by side with one slot for C's row (A16).
- **Waiting on shows from the moment the event is made** (Dec 15, on the simulator): nobody has answered yet, so a new event reads "Waiting on 7". He considered holding it a day and kept it as built.

**Part A**

- **A1.** `nudges.via` (`one`, `all`, `auto`) instead of a true/false automatic mark.
- **A2.** The automatic per-kind check allows 23 hours since the last nudge of that kind, so a 9:10 hand nudge doesn't push the next 9 AM run a day.
- **A3.** A pay nudge is kind `balance` with the event set, so Owed to you shows Nudged after Nudge all too.
- **A4.** The `auto_nudge_*` columns are readable by anyone who sees the event; they only say how often the host asks.
- **A5.** Nudges off still writes the `nudges` row (the host's screen looks the same), but no bell row and no push. A balance nudge with no event writes its bell row, and its push is held back when every shared group has nudges off.
- **A6.** A 1.5 phone gets an answer-only `event_nudge` as `rsvp_nudge`; pay or bring nudges reach it not at all.
- **A7.** A payment-only nudge follows the Balance reminders setting; any other follows RSVP nudges.
- **A8.** The pay note names the cost as written: "sent a reminder about Groceries" (the board writes "the groceries").
- **A9.** The bring words name one item, two, or the first two "and more".
- **A10.** An automatic title counts down: "is in 3 days", "is tomorrow", "is today".
- **A11.** Three owner-only helpers keep the five functions from repeating queries.
- **A12.** No new error codes.
- **A13.** The push words live in `lib/l10n/app_en.arb` (required by `check_push_words.py`).
- **A14.** A half-hour zone such as India gets its automatic nudges at 9:30.
- **A15.** Nudge all's once a day counts per host and event whatever `asks` was; people on none of the asked lists are neither nudged nor counted.
- **A16.** Part C's row is its own widget in B's one slot.

**Part B**

- **B1.** Ticks pop only on the tiles a Nudge all just reached; reopened the same day, Nudged today with no ticks, as `V2NudgeSent`.
- **B2.** After a nudge, No answer yet reads "Asked today" (the board still says "Asked 5 days ago").
- **B3.** The `event_nudge` bell row's words (`inboxEventNudge`, `inboxEventNudgeAuto`) are new; no board draws the row.
- **B4.** Waiting on shows on past events too, as someone can still owe for one.
- **B5.** With Waiting on beside the faces, the going counts move under them.
- **B6.** A refusal shows the event's not-found way back; a refused Nudge all says "Something changed since this loaded" with Retry.
- **B7.** The tick's size and offsets are named amounts in `lib/core/theme/nudge_amounts.dart`.

**Part C**

- **C1.** `V2NudgeDown` draws the retired Settings tab; the switch sits under Mute this group on Group settings.
- **C2.** The switch is on while nudges come.
- **C3.** The row reads the event's own `auto_nudge_*` columns, not `event_waiting`.
- **C4.** Each switch and pace saves as it changes; no Done. A failed save goes back with a Retry toast.
- **C5.** All three off is Off, and the pace is kept for next time.
- **C6.** While loading, the row has no line; if it can't be read, "Couldn't load this. Tap to try again."
- **C7.** `GroupSummary.nudgesOff` lives in `lib/features/groups/`; a group list saved before nudges-1 reads as nudges on.
- **C8.** The sheet's tick size is `AutoNudgesAmounts.tickIcon`, not exported from `theme.dart`.
- **C9.** The sheet has its own `ToastHost`.

**At the close**

- The review found no must-fix and no screen that two parts changed in conflict; the only shared screen, Who hasn't, has C's row in B's slot as the plan's change set out.
- The Nudges switch also quiets Secret Santa and date poll nudges from that group (A5 covers every nudge kind, through `send_nudge`), which the switch's line ("Asks to answer, pay or bring something") covers loosely. Caleb heard this on the simulator walk on Dec 15.

## Names added or changed

In `docs/names.json`, under server functions: `event_waiting`, `nudge_all`, `set_auto_nudges`, `set_group_nudges_off`, `send_auto_nudges`, `event_waiting_people`, `nudges_off_for`, `event_nudge_data`; push and notification kind `event_nudge`. No new table, screen tab or rename. New strings start `waiting`, `nudgeAll`, `inboxEventNudge`, `autoNudges`, `manageNudges` and `pushNudge`.

## Known bugs and rough edges

- A balance nudge to someone with nudges off still writes their bell row (A5); only its push is held back.
- `service_role` keeps execute on the four functions a person calls; without a signed-in person they refuse with RD001.
- The pay push reads "about Groceries" with the cost's own capital (A8), where the board reads "the groceries".
- `nudge_all`'s `asks` has no screen yet; Chat piece 6 (PR 102) is its first user.

## Look changes

From PR 99: new goldens `V2NudgeEvent`, `V2NudgeWho`, `V2NudgeSent`, `V2NudgeAuto`, `V2NudgeDown` with their dark twins; the 14 Group settings goldens (`MvpManage`, `MvpManagePhoto`, `MvpManageRemove`, `MvpManageTransfer`, `MvpManageMember`, `MvpManageLeave`, `V2ManageMute` and their `Dark…` twins) gain the Nudges row. The close changes no golden.

## Done-when checks

1. **Passed** in the database tests (`supabase/tests/nudges_flow_test.sql`: the three lists) and widget tests (`test/features/waiting/who_hasnt_screen_test.dart`: host only), and on the simulator on Dec 15 (Jordan saw Waiting on 5 and the three lists; Sam had no button). Real phones: phone steps 1.
2. **Passed** in `nudges_flow_test.sql` (one `event_nudge` per person, whatever lists) and `who_hasnt_screen_test.dart` (one call, Nudged today); on the simulator Sam's bell had one row. **Not run:** a push on a real phone (phone steps 2).
3. **Passed** in `nudges_flow_test.sql` and `supabase_waiting_repository_test.dart` (RD016 with when it comes back) and `who_hasnt_screen_test.dart`; on the simulator Nudged today stayed after reopening. Real phones: phone steps 2.5.
4. **Passed** in `nudges_flow_test.sql` (`send_auto_nudges` at 8 and 9 AM, each pace, the three-per-thing cap, after the event starts, a half-hour zone, after the host left). **Not run:** a real automatic push on staging (phone steps 4).
5. **Passed** for the server and the switch: `nudges_flow_test.sql`, `send_pending_test.ts`, `test/features/manage/manage_nudges_test.dart`; the switch turned off and on on the simulator. **Not run:** on two real phones, with a reminder still arriving (phone steps 5.1 to 5.3).
6. **Passed:** `nudge_words_test.ts` feeds an amount into every variant and finds none in the words; `nudges_flow_test.sql` finds none in any `event_nudge` bell row. **Not run:** the lock screen itself (phone steps 2.2, 4.1).
7. **Passed:** `supabase/tests/nudges_access_test.sql` (42), and the access audit at the close (below).
8. **Server half passed:** `send_pending_test.ts` (a 1.5 phone gets the answer-only nudge as `rsvp_nudge` and nothing for pay). **Not run:** a phone on 1.5 (phone steps 5.4).
9. **Passed** for the goldens: all five boards, light and dark, match on `dev` (CI's board-shot suite), with Who hasn't and the sheet checked at the largest text on a small phone in widget tests. **Not run:** the smallest real phone (phone steps 6).

## Checks at the close

On `dev` at `4be878b` (PR 99 merged), on `nudges-1/close`:

- GitHub CI on the push to `dev` at `4be878b` (run 49579586287): every job passed, including the full Flutter suites in eight parts with the board shots, the migrations and access tests on the real local stack with `db lint` and the security advisors, the Edge Function tests and the Android build.
- `python3 scripts/check_all.py`: clean (names, refs, 1,828 Dart files, release guards, push words, 169 built boards).
- Database tests on a scratch Postgres 16 with pgTAP (no Docker in the cloud thread; `local-db-tests` recipe): 91 of 92 files pass, including `nudges_flow_test` (70) and `nudges_access_test` (42). `events_text_rules_test` fails 2 tests only on the stand-in (its invisible-character regex), as before this piece; CI runs it on the real stack.
- `/rls-audit` (the `rls-auditor` subagent, on the scratch Postgres): no failures. Every public table has row-level security and a policy; every new definer function sets `search_path` and checks the caller. Probed as the host, a member and a non-member: a member or stranger calling `event_waiting`, `set_auto_nudges` or `nudge_all` gets RD007 (so the event's existence isn't revealed); a non-member's `set_group_nudges_off` gets RD006; nobody, the host included, selects `memberships.nudges_off` from the table; direct writes to `nudges`, `memberships.nudges_off` and `events.auto_nudge_*` are refused; `anon` runs none of the new functions; `send_auto_nudges` and the three helpers run for neither `anon` nor `authenticated`. `nudge_all` with a valid `asks` from a non-host wasn't probed; its code checks the host right after validating `asks`, before anything else. One note to decide: members can read an event's `auto_nudge_*` columns (A4, below in open questions). No key that bypasses row-level security is in the app or the repo.
- `reviewer` pass over the whole piece against the plan: no must-fix. Notes: the `asks` change is Caleb's (A15); the pay note's capital (A8); the Look changes match PR 99's list.

## Where the next piece picks up

1. **Chat piece 4** (PR 100): Caleb's merge next. Nudges' migrations already come before Chat 4's, so nothing is renamed.
2. **Chat pieces 5 and 6** (PRs 101 and 102) after it; piece 6's card reuses `WaitingButton`, `waitingCount(ref, eventId)`, `nudgeAllProvider` / `NudgeAllBar` and `nudge_all(event_id, array['answer'])`. Chat piece 6 is unblocked by Nudges once piece 5 is in.
3. **Real phones** (Caleb): `nudges-1-phone-steps.md` with the money-1 and Chat steps, against staging, before a 1.6.0 release carries them.
