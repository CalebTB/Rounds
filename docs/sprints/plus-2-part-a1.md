# Rounds+ piece 2 · Part A1 · The voice on the server

Built Dec 27, 2026 on `plus-2/voice-server`, from `docs/sprints/plus-plan.md` with its amendment 2 (approved by Caleb on Dec 27, 2026), piece `plus-2`, Part A1. Cut from `dev` at `0ff411a`. Its own pull request into `dev`: "Plus 2 · Part A1: the nudge voice on the server". `plus-1` Part G commits the amended plan.

The close folds this note into `docs/sprints/plus-2.md`.

## What was built

The server's half of Builds 2. The owner of a group with Rounds+ can pick how its nudges are worded, and every nudge push then goes out in that voice. No screen: until Part A2 nobody can pick, so nothing changes for anyone.

- The words are `V2NudgeVoiceWords`' from the live canvas, word for word: 16 nudge bodies, each in Playful and Dry. The one the board lacks, two things to bring, is Decided 25's. Standard is today's words, untouched.
- `V2NudgeVoicePushPlayful` and `V2NudgeVoicePushDry` are pictures of a lock screen. `voice_test.ts` holds their words.

## What was left out, and why

- The row, the picker and the bell: Part A2.
- Live updates of the pick (`supabase_realtime`): the plan doesn't ask for it, and nothing on a member's phone shows the pick.

## Schema changes

`20261227230000_nudge_voices.sql`

- Table `group_nudge_voices`: `group_id` (the key), `voice` (standard, playful, dry), `picked_by`, `picked_at`. Members read their group's; nobody writes it directly. It goes with its group.
- `set_nudge_voice(group_id, voice)`, `nudge_voice(group_id)`, and two internal ones: `nudge_voice_now(group_id)`, the rule in one place, and the trigger function `voice_nudge`.
- Trigger `notifications_voice_nudge`, before a nudge's row is added.
- The comment on `notifications.data` gains a sentence. `notify_people` and the money functions are untouched.

No new error code. RD120 to RD124 are still free.

## Decisions made along the way

All defaults, waiting on Caleb.

- **A1-1.** A group without Rounds+ is refused whatever it picks, Standard included. Its nudges are Standard anyway.
- **A1-2.** The order of refusals: signed out, not in the group, not the owner, no Rounds+, then a voice that isn't one of the three. Someone outside the group learns nothing about its pass.
- **A1-3.** Picking the voice the group already has succeeds and changes nothing, `picked_at` included.
- **A1-4.** The pick is the group's: it stays when the owner hands the group over or leaves, and the new owner can change it.
- **A1-5.** A Standard nudge carries no `voice` at all, so its row is exactly as before.
- **A1-6.** Apple's days of grace count as Rounds+, and a refund ends the voice at once, as for every paid rule (`group_has_plus`).
- **A1-7.** A phone on 1.5, which gets a nudge to answer as the older kind, gets it in the voice too, since the server writes the words.

## Names added or changed

`group_nudge_voices`, `set_nudge_voice`, `nudge_voice`, `nudge_voice_now`, `voice_nudge` in `docs/names.json`. The table's row is in `docs/spec/v1-feature-spec.md`, covered by Caleb's approval of amendment 2.

## For the other parts

**Part A2** gets:

- `nudge_voice(group_id)` returns `standard`, `playful` or `dry`: the voice that counts now. RD001 `not_signed_in`, RD006 `not_a_member`.
- `set_nudge_voice(group_id, voice)` returns nothing. RD001, RD006, RD021 `not_owner`, RD105 `plus_only`, 23514 for an unknown voice, 23502 for none.
- `data.voice` on a nudge's bell row, `playful` or `dry`, on the kinds `rsvp_nudge`, `event_nudge`, `poll_nudge`, `santa_nudge` and `balance_nudge`. Missing means Standard. Read an unknown one as Standard, as `send-push` does.
- The push words are in the strings file too, as `pushNudgeAnswerBodyPlayful` and so on: today's key with `Playful` or `Dry` on the end.
- To try it on a test database: `select public.set_test_plus('<group id>', 'active')`, then `select public.set_nudge_voice('<group id>', 'playful')`, both as the owner.

**`plus-3` Part N** (pull request 196): this one merges first, since its migration is dated before N's. If N goes first, this migration takes a later date before it merges. The two migrations and all database tests pass together (117 files). They meet in `docs/names.json`, the end of `app_en.arb` and its generated files, and `send-push`'s README. The second to merge keeps both and runs `flutter gen-l10n` and `scripts/export_push_words.py` again.

## Known bugs and rough edges

- A phone on 1.6 gets the voiced push while its bell reads Standard (Decided 27).
- `send-push` has to be deployed along with the migration for the voices to be heard. With only one of the two, every nudge reads as today.

## Done-when checks

| Line | Result | How |
| --- | --- | --- |
| Only the owner sets it | passed | `nudge_voice_test.sql`, as each of the seven test people |
| A free group can't | passed | same: never had a pass, lapsed |
| A nudge written in a Playful group carries `playful` | passed | same: all five kinds, by hand, Nudge all and automatic |
| After Rounds+ ends none does, and again after a renewal | passed | same, with grace days and a refund |
| A one-off's nudge carries none | passed | same |
| A member of another group can't read the pick | passed | same: the table and the function |
| Every nudge body in each voice; names, times, amounts and things to bring untouched | passed | `voice_test.ts` |
| `/rls-audit` run | passed | no gap from this migration |

## Phone steps

None. A2's.

## Checks

- Database tests: 116 of 116 files on a scratch Postgres 16 (no Docker in a cloud thread), `nudge_voice_test.sql` 71 checks.
- `send-push`: 208 Deno tests.
- `check_all.py` clean, with the push words check. `selftest.py` 174 of 174. `flutter analyze` clean.
- `/rls-audit`: no hole in the new table, functions or trigger. It noted three older tables with row-level security on and no policy (`pass_tokens`, `event_photo_trash`, `pass_charges`). The phone has no grant on any of them, so nothing is readable.
