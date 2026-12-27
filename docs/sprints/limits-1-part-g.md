# Raised limits piece 1 · Part G · Groundwork

Built Dec 27, 2026 on `limits-1/groundwork`, from the approved raised limits and search plan with amendment 1 (Caleb, Dec 27, 2026), Part G. The plan is `docs/sprints/limits-search-plan.md`. Cut from `dev` at `b3bacaa`. Pull request 178 into `dev`: "Limits 1 · Part G: groundwork".

The close folds this note into the piece's own note. `limits-1` B and C and `search-1` B start from this branch's head.

## What was built

No screen. Three things the other parts stand on.

- **The plan in the repo.** `docs/sprints/limits-search-plan.md` and `docs/sprints/2.0-plan.md`, copied unchanged from the project files (amendment 1).
- **The approved boards in `design/`.** 49 boards with their dark twins and six motion boards (Motions 74 to 77; 75 is three boards), copied byte for byte by script from the canvases, and listed in `design/INDEX.md` and `design/index.json` under the pieces `limits-1` and `search-1`. Nothing was drawn or changed by hand.

  | Canvas | Version copied |
  | --- | --- |
  | Rounds · Chat | `1798391316-1bf5` |
  | Rounds · Birthdays | `1798391045-f052` |
  | Rounds · Find a date | `1798391434-f039` |
  | Rounds · Search | `1798391049-2089` |

- **The phone's one place to ask what a group has**, in `lib/core/config/`, read from the server's `group_limits`:
  - `groupLimitsProvider(groupId)` gives whether the group has Rounds+, any emoji, the three numbers, and the crew chat's keep days, `locked_before` and `clears_at`.
  - `groupHasPlusProvider(groupId)` gives whether to show what only a Rounds+ group has. It answers first from what the phone remembers (Decided 18).
  - `liveGroupLimitsProvider(groupId)` keeps the limits current while a screen shows.
- **The crew chat's copy on the phone** goes by its group's limits (`chat_thread_controller.dart`, `chat_body.dart`). A kept chat's copy gets a clearing moment, so start-up no longer drops it, and locked messages leave the copy.

Every file this part touched:

| File | Why |
| --- | --- |
| `docs/sprints/limits-search-plan.md`, `docs/sprints/2.0-plan.md` | The approved plans, unchanged |
| `design/screens/light/`, `design/screens/dark/`, `design/motion/` | 104 boards, new |
| `design/INDEX.md`, `design/index.json` | The boards listed, and the two pieces |
| `lib/core/config/group_limits.dart` | New: `GroupLimits`, `CrewChatKeep` |
| `lib/core/config/group_limits_repository.dart`, `supabase_group_limits_repository.dart` | New: the read, and the live pass changes |
| `lib/core/config/group_plus_memory.dart`, `prefs_group_plus_memory.dart` | New: what the phone remembers |
| `lib/core/config/group_limits_controller.dart`, `group_has_plus.dart`, `group_limits_providers.dart` | New: the providers |
| `lib/features/chat/chat_thread_controller.dart`, `chat_body.dart`, `chat_providers.dart` | The crew chat's copy; the last is a comment only |
| `test/support/fake_group_limits_repository.dart`, `memory_group_plus.dart` | New: the fakes |
| `test/support/app_harness.dart`, `test/features/chat/chat_test_kit.dart` | The fakes wired in (see G8) |
| `test/core/config/` (four files), `test/features/chat/crew_chat_copy_limits_test.dart` | New tests |
| `test/theme/token_contrast_test.dart` | One colour pair the new boards draw (see G10) |
| `docs/sprints/limits-1-part-g.md` | This note |

## What was left out, and why

- **Every screen.** Nothing reads the limits yet but the crew chat's copy. Parts B and C and `search-1` B do.
- **The strings file and `docs/built-boards.json`.** This part adds no word and builds no board.
- **A line in the sign-out flow.** No part owns `lib/features/settings/sign_out_flow.dart`. The memory forgets by itself (G2).
- **Hiding locked messages on screen.** Part C draws the crew chat's lines. This part only keeps them out of the phone's copy.

## Schema changes

None.

## Decisions made along the way

All defaults, waiting on Caleb.

- **G1: this part builds the remembered answer of Decided 18.** Both `limits-1` B and `search-1` B need it, and it belongs with the one place that asks.
- **G2: "forgets at sign-out" is the memory's own job.** When the signed-in person changes, what was kept for the one before is removed. Keys are per person, so nobody reads another's, and keeping the next person's first answer drops anything left.
- **G3: a kept crew chat's copy clears a year from the last time it was read online.** A Rounds+ group keeps every message, so there is no real clearing moment, and a copy without one is dropped at start-up. It gets now plus `crew_chat_keep_days`, moved on by every online read. The other choice was now plus the 60 lapse days.
- **G4: pass changes are heard for every group the person can read, not one.** A removed pass sends only its own id, and Supabase Realtime drops a delete narrowed by another column. Passes change rarely, so another group's costs one small read.
- **G5: screens keep the limits current with `WhileShown`,** the app's own way: it covers a screen opening, showing again, Rounds coming back to the front, and a live pass change.
- **G6: the providers take a group id that is never null.** A one-off, and someone in no group, keep reading the `app_config` providers as the plan says.
- **G7: locked messages are left out when the copy is written,** and the copy is written again when the limits land or change.
- **G8: the fakes are wired into the shared test harness.** `app_harness.dart` and `chat_test_kit.dart` are outside the files this part owns, but without them every test that opens a crew chat would reach for the real Supabase. Each gained a parameter and nothing else.
- **G9: the limits are kept per person and group.** One person's answer is never shown to the next person on the same phone, even for a moment.
- **G10: the contrast test holds one more pair, `onMint` on `rose`.** Nine of the new dark boards draw a rose face's initial with mint's ink where rose's own was meant. Both are the same colour in light and in dark, so nothing looks wrong, and the pair passes. The boards should name `on-rose`; that is a fix on the Chat canvas, then a fresh copy.

## Names added or changed

None in `docs/names.json`: no table or server function. `group_limits` and `group_passes` were already there.

## For the other parts

Read these three, all in `lib/core/config/group_limits_providers.dart`:

| Read | For |
| --- | --- |
| `ref.watch(groupLimitsProvider(groupId))` | An `AsyncValue<GroupLimits>`. Its `value` is null while it loads, if it failed, or with nobody signed in: show the free look, from the `app_config` providers |
| `ref.watch(groupHasPlusProvider(groupId)).value ?? false` | Whether to show the seventh spot or the glass. There at once from the phone's memory |
| `WhileShown(listen: liveGroupLimitsProvider(groupId), child: …)` | Round any screen that uses either. It reads the limits again when the screen opens, shows again, Rounds comes back, or a pass changes |

- **Motion 76's pop.** `groupHasPlusProvider` going from `AsyncData(false)` to `AsyncData(true)` is Rounds+ really starting. A first answer of yes is not a start.
- **Never read `with_plus`.** `GroupLimits` leaves it out on purpose.
- **No group, no limits.** With a null group id, read `santaLimitsProvider`, `chatPollLimitsProvider` or `pollLimitsProvider` as today.
- **The wishlist's number is the person's,** the best of their groups, so any group of theirs gives the same one.
- **The crew chat already listens** to `liveGroupLimitsProvider` (`chat_body.dart`). Part C needn't add it there.
- **Tests.** `pumpApp` and `appOnFakes` take `groupLimits:` (`FakeGroupLimitsRepository`, a free group by default) and `groupPlus:` (`MemoryGroupPlus`). `fakePlusGroupLimits` and `fakeLapsedGroupLimits(...)` are ready, and `fake.change(groupId, limits)` is a live pass change. `ChatWorld` has `groupLimits`.
- **`design/INDEX.md`, `design/index.json`** are also changed by the photos pull request (171). Whichever merges second keeps both sets of lines.
- **For the close:** `docs/SOURCES.md` lists no Rounds · Search canvas yet.
- **`docs/sprints/2.0-plan.md` is the plan as it stood at amendment 1** (Dec 27, 11:23 AM Central). The project files' copy changed again half an hour later, for the price and for address search. That is the places amendment's to commit, not this part's.

## Known bugs and rough edges

- **A pass change is not checked against a real server here.** The listening on `group_passes` is written from Supabase's documented behaviour and has no test; the phone steps below cover it.
- **Two small reads when a crew chat opens:** one for opening, one when the live listening joins. The second is what catches a change made in between.
- **If sign-out lands while a read is on its way,** that read's answer can be kept after the forgetting. Only the same person can read it back, and the next person's first answer removes it.
- **Offline, an old copy can still show messages that have since been locked,** until the phone next reaches the server.

## Done-when checks

The plan gives Part G no line of its own. Decided 18 and the notes under Part G are covered by tests:

| What | How it was checked |
| --- | --- |
| Read once, read again quietly, kept through a failed read | `test/core/config/group_limits_providers_test.dart`, passed |
| Read again on open, on a pass change, on coming back | Same file, passed |
| Remembered answer first, the server's after; free look when unknown | Same file, passed |
| Forgotten when someone else signs in or the person signs out | Same file, and `prefs_group_plus_memory_test.dart`, passed |
| A Rounds+ group's crew chat copy survives start-up | `test/features/chat/crew_chat_copy_limits_test.dart`, passed |
| Locked messages leave the copy | Same file, passed |
| A free group's copy is as before | Same file, and `crew_chat_pushes_test.dart` unchanged, passed |

## Phone steps

Nothing new shows on screen in this part. These two are worth doing once Part C or `search-1` B gives something to look at, on staging with the test switch:

1. Sign in as someone in a group. Open the crew chat, send a message, then turn Rounds+ on for the group with the test switch. Turn on Airplane Mode, close Rounds fully and open it again. The crew chat still shows its messages.
2. With the crew chat open and online, turn Rounds+ on, then off, with the test switch. Nothing should flicker or fail. Parts B and C make the change visible.

## Checks

- `python3 scripts/check_all.py`: clean (names, references, Dart, release guards, push words, 238 built boards, 9 tour stops).
- `flutter analyze`: no issues.
- CI's first run failed one test, `test/theme/token_contrast_test.dart`: the new boards draw a pair it didn't list (G10). With the pair added it passes, here and with `test/docs` and `test/theme`.
- `flutter test test/core/config test/features/chat`: all passed. The crew chat's other screens (`chat_plan`, `chat_suggest`, `chat_cards`, `chat_poll`, `headcount`, the crew card, the inbox row, friends pushes): all passed.
- The whole suite and the board shots were left to CI on the pull request.
- No database change, so no database tests.
