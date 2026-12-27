# Rounds+ piece 3 · Part N · Telling people, and renewals

Built Dec 27, 2026 on `plus-3/split-notice`, from the approved plan `plus-plan.md` with its amendment 2 (approved by Caleb on Dec 27, 2026, 4:54 PM Central), piece `plus-3`, Part N. Cut from `dev` at `0ff411a`. Its own pull request into `dev`: "Plus 3 · Part N: telling people about a split".

`plus-1` Part G puts amendment 2 in the repo. Until it merges, `docs/sprints/plus-plan.md` here is the plan without it.

The close folds this note into `docs/sprints/plus-3.md`.

## What was built

The server's half of Builds 2 and 4 that Part A left open (its A11). No screen. Under `lib/`, only the two push strings.

- **A split tells everyone in it but the buyer.** One bell row each, of the new kind `pass_split`, with that person's own share, written inside `split_pass_cost`. The push is titled with the group's name and reads "Sam split Rounds+ among 7 of you. Your share is $3.57."
- **Undoing a split takes those rows away,** seen or not, pushed or not. One not yet pushed is never sent.
- **The push follows the Balance reminders switch and the group's mute,** and goes only to phones on 2.0.0 or later (`app_config`'s `pass_split_min_app_version`).
- **A monthly pass stops asking after one "Not this time".** Later monthly charges of that pass start with their ask closed, and one that landed while the card for the month before was still up is closed with it. A yearly pass asks once at each renewal, as before.
- **`pass_split_asks` says who shared it last time:** `last_user_ids` and `last_people_count`.
- **No push to the buyer at a renewal.** The card on Home is the ask.

## Schema changes

`supabase/migrations/20261227231500_pass_split_notice.sql` (its header lists everything):

- `notifications`: the kind `pass_split`.
- `app_config`: `pass_split_min_app_version`, "2.0.0".
- `pass_charges`: `ask_declined_at`, when the buyer said "Not this time", and the trigger `keep_split_ask_closed`.
- Replaced with the same arguments: `split_pass_cost`, `unsplit_pass_cost`, `close_pass_split_ask`, `drop_refunded_split`.
- Dropped and made again, for its two new columns: `pass_split_asks`.
- No new error code. RD125, the first kept for this part, is still free.

Every file this part touched outside its own new ones:

| File | Why |
| --- | --- |
| `supabase/functions/send-push/` | The new kind's words, switch, version gate and tap data, their tests, and the README |
| `lib/l10n/app_en.arb`, its generated files, `push_words.json` | `pushPassSplitTitle` and `pushPassSplitBody` |
| `docs/names.json` | `pass_split` and `keep_split_ask_closed` |
| `docs/spec/v1-feature-spec.md` | The kind and the setting (Caleb's yes is amendment 2's approval), and `ask_declined_at` (his yes in the thread, Dec 27) |
| `supabase/tests/group_cost_test.sql` | One check said a split tells nobody. It now says the three others are told |

## Decisions made along the way

All defaults, waiting on Caleb.

- **N1: "Not this time" is kept on the charge,** and a later monthly charge looks for it. The plan allowed either table. On the pass it would have been in a table members read.
- **N2: "Not this time" on a monthly pass's first charge ends the asking too,** if the phone calls `close_pass_split_ask` for it. The plan says any monthly charge.
- **N3: after a monthly pass moves to yearly, the yearly charge is asked about.**
- **N4: a refund takes away the bell row of each person whose unpaid share it removes.** The plan names only undoing; the reason is the same, the bell never asks for a share that is gone. Someone who had paid keeps theirs.
- **N5: `last_user_ids` holds only people still in the group,** so all of them can be in the next split. `last_people_count` counts everyone who was in it, for "Last time, 7 of you shared it".
- **N6: a charge Apple refunded doesn't count as "last time".** Its unpaid shares are gone, so its list of people would be short.
- **N7: splitting counts as adding a cost** in the hourly limit on costs (`rate_expenses_max_count`, RD047), now that it sends pushes. Otherwise splitting and undoing over and over could push a whole group without end.

## For the other parts

**Part M: the bell and the push.** A `pass_split` row has no `event_id`. Its `actor_id` is the buyer, its `group_id` the group, and its `data`:

| Key | What it is |
| --- | --- |
| `actor_name` | The buyer's first name |
| `group_name` | The group's name |
| `expense_id` | The cost |
| `amount_cents` | What Apple charged |
| `people_count` | Everyone in the split, the buyer too when they are in |
| `share_cents` | This person's own share |

The push's data is `kind`, `notification_id`, `group_id`, `expense_id` and `actor_id`: Pay, and a tap on the push, open Settle up with `actor_id` in `group_id`. An app that doesn't know the kind leaves the row out of the bell and its count.

**Part B: the renewal card.**

- `pass_split_asks()` rows gain `last_user_ids` (the longest in the group first, the buyer too when they were in it) and `last_people_count`. Empty and 0 mean the charge before wasn't split, was refunded, or there was none.
- "Not this time" is still `close_pass_split_ask(charge_id)`. On a monthly pass it is the last ask. Closing an ask that a split already answered changes nothing.
- `pass_cost`'s `ask_open` is false for a monthly renewal nobody will be asked about; `state` is still `open`, so the pass page can offer the split.
- `split_pass_cost` can now also answer RD047 `too_many_writes`.

**On the local stack,** `set_test_plus` makes a yearly pass only, so the monthly rule can't be walked by hand. The database tests cover it.

**`hidden-1` (pull request 194).** Its test `test/l10n/rounds_plus_words_test.dart` lists every sentence that says Rounds+ and the one file in `lib/` that shows it. `pushPassSplitBody` says Rounds+ and no file in `lib/` shows it: the server sends it, to a group that has Rounds+. It merged first, so the push is on that test's list here, among the ones that are only sent: no file in `lib/` may show it.

## Known bugs and rough edges

- **A split with one other person, the buyer left out,** reads "among 1 of you". The boards have no words for it. A line such as "Sam split Rounds+ with you. Your share is $24.99." would need Caleb's yes.
- **"Not this time" on a monthly pass is for good:** a later split from the pass page, or a lapse and a new purchase on the same Apple subscription, doesn't start the asking again. Moving to yearly does (N3).
- **A push already on its way** when a split is undone still arrives.
- **A test pass turned off** takes its splits with it but leaves their bell rows. Test switch only.
- **No real push has been sent.** Staging has no push secrets; the message is tested as far as what is handed to the sender.

## Done-when checks

| Done when | Result | How |
| --- | --- | --- |
| Each person in a split but the buyer gets one row, with their own share | Passed | `pass_split_notice_test.sql` |
| An old phone is sent no push | Passed | `send_pending_pass_split_test.ts`: 1.5 and 1.6 get nothing, 2.0 gets it |
| A monthly "Not this time" ends the asking and a yearly one doesn't | Passed | `pass_split_notice_test.sql` |
| A renewal's ask names last time's people | Passed | `pass_split_notice_test.sql` |
| `/rls-audit` run | Passed | See Checks |

## Phone steps

None for this part: no screen changes, and no phone in the store calls what changed. Parts M and B walk it.

## Checks

- Database tests on a scratch Postgres 16 built from every migration: 116 of 116 files pass, `pass_split_notice_test.sql` (67 checks) and `group_cost_test.sql` (197) among them.
- `deno test` and `deno lint` in `supabase/functions/send-push`: 209 passed, lint clean.
- `python3 scripts/check_all.py`: clean. `flutter analyze`: no issues. The push and inbox Flutter tests pass; the rest are left to CI.
- The access rules were audited by the `rls-auditor` on a copy of the built database. Nobody can read, write or cause a row they shouldn't. It found one gap, now fixed with tests: a renewal that landed while the card for the month before was still up was asked about again. The same at the very same moment was run by hand with two sessions: the renewal waits and starts closed. It also noted that splitting and undoing can push a group up to the hourly limit on costs, 30 times (N7).
