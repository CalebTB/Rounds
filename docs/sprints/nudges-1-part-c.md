# Nudges piece 1 · Part C · Automatic nudges and turning them down

Built Dec 15, 2026 on `nudges-1/auto-nudges`, cut from `nudges-1/who-hasnt` at `1e4e8f9`, from `docs/sprints/nudges-1-plan.md`, Part C, with the change Caleb approved on Dec 14 (11:00 PM Central, `chat-4-6-together.md`, "Changes to nudges-1", 2): Parts B and C run at the same time, C's Automatic nudges row is a widget of its own, and B leaves one empty slot for it on Who hasn't. This branch is merged onto `nudges-1/who-hasnt` for the piece's one pull request into `dev` (Decided 3), so it has no pull request of its own.

The close folds this note into `docs/sprints/nudges-1.md`.

## What was built

Builds 4 and 7, and the app side of 5.

- **The Automatic nudges row**, `AutoNudgesRow(eventId:, eventTitle:)` in `lib/features/waiting/auto/auto_nudges_row.dart`: the whole card as V2NudgeWho and V2NudgeAuto draw it (one row on `surface`, the bell on its `bg` tile, "Automatic nudges", its line, the chevron). "Off. Rounds can ask for you." until the host turns something on, then "On. Answers and payments, every 2 days at most." for every mix of the three and each pace. A tap opens the sheet. It reads and sets its own choices, so the screen that holds it passes only the event's id and title.
- **The Automatic nudges sheet** (V2NudgeAuto), `auto_nudges_sheet.dart`: "Rounds asks for you, for Friendsgiving only.", the Answers, Payments and The bring list switches, How often at most (Once a day, Every 2 days, Once a week) with the tick on the one picked, and "Three asks at most for each thing. Answers and the bring list stop when the event starts." It rises as every sheet does (Motion 10); the switches and the tiles move as Motion 11 has them (`AppSwitch`, `Pressable`).
- **State and data**: `AutoNudges` and `AutoNudgePace` (the model), `AutoNudgesRepository` with `SupabaseAutoNudgesRepository` (reads the event's `auto_nudge_*` columns, sets them through `set_auto_nudges` with all five arguments), and `AutoNudgesController` behind `autoNudgesProvider(eventId)`, which the row and the sheet both watch, so the row behind the sheet changes with each switch.
- **The group's Nudges switch** (V2NudgeDown), `lib/features/manage/manage_nudges_row.dart`: under Mute this group on Group settings, for the owner and a member alike, "Nudges · Asks to answer, pay or bring something. Event reminders still come.", on while nudges come. Off calls `set_group_nudges_off(target_group_id, off)` (Part A).
- **Groups**: `GroupSummary.nudgesOff` read from `my_groups()`'s `nudges_off`, `GroupsRepository.setNudgesOff`, and `MyGroups.setNudgesOff`, which moves the switch at once and back if it didn't save, as `setMuted` does (the two now share one helper).
- **Words**: 27 keys in `lib/l10n/app_en.arb`, all `manageNudges*` or `autoNudges*`, placed after `manageMuteFailed`; `lib/l10n/generated/` remade.
- **Tests**: `test/features/waiting/auto/` (the row, the sheet, saving, going back with a toast, a failed read, the largest text on a small phone, and every line's words), `test/features/manage/manage_nudges_test.dart` (owner and member, the order of the rows, off and on again, going back with a toast, a copy saved before nudges-1, sizes on the smallest and largest phone at the largest text). `FakeAutoNudgesRepository` and `FakeGroupsRepository.setNudgesOff` in `test/support/`; `pumpApp` takes `autoNudges` and gives every app test an off one by default.
- **Goldens**: `V2NudgeDown` and `DarkV2NudgeDown` (`test/board_shots/nudges_1_auto_shots.dart`), and the Group settings goldens retaken (Look changes).

## What was left out, and why

- **The V2NudgeAuto goldens.** The board draws the sheet over Who hasn't, which Part B is building at the same time on `nudges-1/who-hasnt`. They are made once the two are merged (below). Nothing checks for them until then, as `V2NudgeAuto` isn't in `docs/built-boards.json` yet.
- No server change: Part A has `set_auto_nudges`, `set_group_nudges_off` and `nudges_off` in `my_groups()`.

## For the merge onto `nudges-1/who-hasnt`

Agreed with Part B's thread on Dec 15:

1. In `lib/features/waiting/who_hasnt_screen.dart`, fill the slot: `WhoHasntPage(…, autoRow: AutoNudgesRow(eventId: eventId, eventTitle: <the event's title>))`. B places it after the Bringing list, `space-5` under it, above the pinned Nudge all.
2. Files both parts change, each in its own lines, so a conflict there is only both sets kept: `lib/l10n/app_en.arb` (then `flutter gen-l10n`; `dart format` rewraps two lines of `app_localizations_en.dart`'s expense words, which go back as they were), `test/board_shots/board_shots.dart`, `docs/built-boards.json`, and `test/support/app_harness.dart` if B adds a fake there too.
3. Add the V2NudgeAuto shot to `nudges_1_auto_shots.dart` and its entry to `docs/built-boards.json`: Sam hosting with Who hasn't open, the event's choices put in the world's `FakeAutoNudgesRepository` as answers and payments, every 2 days, then a tap on "Automatic nudges". Make its goldens with `flutter test --update-goldens test/board_shots/board_shots_test.dart --name V2NudgeAuto`.
4. A test that pumps Who hasn't outside `pumpApp` needs `autoNudgesRepositoryProvider` overridden; inside `pumpApp` it gets an off one by default.

## Decisions made along the way

All are defaults, waiting on Caleb.

- **C1.** V2NudgeDown draws the group's Settings tab, which the app replaced on Dec 8 with Group settings (V2ManageMute; four tabs kept). The Nudges row sits under Mute this group there, as the plan's Part C says ("beside `manage_mute_row.dart`"), and its golden is Roommates' Group settings as a member, as V2ManageMute's is.
- **C2.** The switch is on while nudges come and off when they're turned down, as the board's off switch is "nudges turned down".
- **C3.** The row reads its choices from the event's own `auto_nudge_*` columns (readable by anyone who sees the event, Part A's A4), not from `event_waiting(…).auto`, so it needs nothing from B's screen. It costs one small read when Who hasn't opens.
- **C4.** Each switch and pace saves the moment it changes, with all five choices; the sheet has no Done, as the board draws none (as Repeats does). A change that didn't save goes back and a problem toast says "Couldn’t change automatic nudges. Check your connection and try again." with Retry; the Nudges switch says "Couldn’t change that. …" as Mute does. Neither toast is on a board.
- **C5.** Turning all three off is off ("Off. Rounds can ask for you."), and the pace is kept for next time. The pace starts at Every 2 days (Decided 8).
- **C6.** While the choices load the row has no line and a tap does nothing; if they can't be read its line says "Couldn’t load this. Tap to try again." and a tap reads again. No board draws either.
- **C7.** `nudgesOff` went on `GroupSummary` in `lib/features/groups/`, outside the files the plan names for Part C, because the switch reads it from `my_groups()` there, as Mute does. A group list saved on the phone before nudges-1 has no `nudges_off` and reads as nudges on.
- **C8.** The tick's 20 points is `AutoNudgesAmounts.tickIcon` in `lib/core/theme/auto_nudges_amounts.dart`, imported where it is used and not exported from `theme.dart`, so Part B's edits there can't clash.
- **C9.** The sheet has a `ToastHost` of its own, as the pay sheet does, so its toast shows over it.

## Look changes

The Nudges row adds one row under Mute this group, so every Group settings golden changes (both themes): `MvpManage`, `MvpManagePhoto`, `MvpManageRemove`, `MvpManageTransfer`, `MvpManageMember`, `MvpManageLeave`, `V2ManageMute` and their `Dark…` twins (`DarkManage`, `DarkManagePhoto`, `DarkManageRemove`, `DarkManageTransfer`, `DarkManageMember`, `DarkManageLeave`, `DarkV2ManageMute`). Nothing else on them moved. New: `V2NudgeDown`, `DarkV2NudgeDown`.

## Done-when checks

- **5 (app side).** The switch turns nudges down for one group, at once, and back on (`manage_nudges_test.dart`). That no nudge then arrives, by hand or automatic, that reminders still come and that the host's screen looks the same are Part A's server tests (`nudges_flow_test.sql`, `send_pending_test.ts`) and the close's phone steps.
- **9 (this part's screens).** V2NudgeDown has light and dark goldens and holds on the smallest and largest phone at the largest text. The sheet holds at the largest text on a small phone (`auto_nudges_row_test.dart`). V2NudgeAuto's goldens come with the merge (above).

## Phone steps

For the close, once the piece is together:

1. As a member, Group settings → Nudges off. The host nudges you from Who hasn't: no push, no bell row; their tile still reads Nudged. An event reminder still comes.
2. As the host, Who hasn't → Automatic nudges → turn on Answers and Payments. The row reads "On. Answers and payments, every 2 days at most." Close and open the screen again: it still does.
3. With no connection, flip a switch in the sheet: it goes back and the toast offers Retry.

## Checks

- `flutter test` on what changed: `test/features/waiting/`, `test/features/manage/`, `test/features/your_groups/`, `test/features/groups/`, all passed. Two existing tests changed to fit the new row, without weakening: `manage_owner_test.dart` lists Nudges among Group settings' rows, and `your_groups_test.dart` taps Mute's own switch now that Group settings has two.
- `test/board_shots/board_shots_test.dart`: the 16 goldens above made again on purpose, every other golden unchanged (Flutter 3.50.3, as CI).
- `flutter analyze`: no issues. `python3 scripts/check_all.py`: clean.
- The full suites run on GitHub CI with the piece's pull request.
