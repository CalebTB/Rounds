# Birthday piece 1 · Part G · Groundwork

Built Dec 18, 2026 on `bday-1/groundwork`, from `docs/sprints/bday-1-plan.md`, Part G. No pull request of its own: it goes into `dev` with Part A's "Birthday 1 · The server", and Parts A to E build on its pushed head.

The close folds this note into `docs/sprints/bday-1.md`.

## What was built

Nothing changes on screen. No existing golden changes.

- **The approved plan,** committed unchanged as `docs/sprints/bday-1-plan.md`.
- **The "Design:" commit.** The twelve new boards and their dark twins (`V2BdayCrew`, `V2BdayMember`, `V2BdayCardSigned`, `V2BdayHomeLast`, `V2BdayPushMore`, `V2BdayEnvelope`, `V2BdayHomeDay`, `V2BdayCardThanks`, `V2BdayCrewChatDay`, `V2BdayHomeToday`, `V2BdayYouCards`, `V2BdayPlanAfter`) and Motion 49 (`MotionCardArrives`), copied byte for byte from the canvas Rounds · Birthdays. `design/tokens.json` and `design/system/rounds-tokens.css` gain `tilt-sm`, `tilt-md`, `tilt-lg`, `confetti-turn` and the `display` style (Appendix A). `design/INDEX.md` and `design/index.json` list them under "Birthday piece 1 · The card" (piece `bday-1`), with the five Dec 6 boards this piece builds and Motion 34 moved under it; Motion 27 is marked "Replaced by Motion 49 (Caleb, Dec 16). Not built."
- **The theme.** The generator writes `AppAngles` (`lib/core/theme/generated/app_angles.dart`: `tiltSm`, `tiltMd`, `tiltLg`, `confettiTurn`, in radians, each written as its degrees) and `AppTextStyles.display`.
- **`docs/names.json`:** the four server functions (`sign_birthday_card`, `open_birthday_card`, `birthday_cards`, `queue_birthday_plans`) and the four push kinds (`birthday_heads_up`, `birthday_last_call`, `birthday_card`, `birthday_today`). The tables wait for A (G3).
- **The frame in `lib/features/birthday/`:** the models, the repository interface and an empty stand-in, the providers, the tilted note (`notes/`, complete, with its test and goldens), Home's slot, the plan's rows, and the stubs (table below).
- **Elsewhere:** the routes `AppRoutes.birthdayPlan` and `birthdaySign`; the four push kinds in `PushKind`, with `PushTarget.planId`; Home's slot in `home_plans.dart`; `BirthdayAmounts`; `LimitsRepository.birthdayNoteMaxLength()`; the frame's strings; `FakeBirthdayRepository` with Priya's case, and the test harness's `birthdays:`.

## What was left out, and why

Everything else on screen: the parts build it. The bell rows of the four kinds are left out of the inbox until B and D give them words (G8).

## Schema changes

None.

## Decisions made along the way

- **G1** (default, waiting on Caleb): **the canvas was copied at its live version, `1797482077-6c8d`,** not the plan's `1797467484-3a8d`, which is no longer live. The Dec 6 boards, Motion 27, Motion 34 and the token sheet on the canvas are the same as in `design/`, and the new boards' words match the plan. I couldn't see the canvas's history, so couldn't confirm only notes moved since; the join's design check compares the screens with these boards.
- **G2:** **`docs/SOURCES.md` already had the Birthdays canvas row** (step 4), so it is unchanged.
- **G3** (default): **the two tables, `birthday_plans` and `birthday_card_notes`, are not in `docs/names.json` yet.** `scripts/check_refs.py` fails a table in `names.json` that the spec's data model doesn't have, and the spec rows are Part A's. A adds both names with its migration and spec rows.
- **G4** (default): **the app's repository is `NoBirthdayRepository` until A wires Supabase** (empty lists, every plan not found). `FakeBirthdayRepository` lives in `test/support/` with the other fakes, and the harness puts an empty one in by default (`pumpApp(birthdays: ...)`).
- **G5** (default): **Home's slot sits in `home_plans.dart`,** beside Coming up and `SplitOffersSlot`, not in `home_scroll_body.dart` as the plan names: that is where Coming up is drawn. It shows in the Up next and All over shapes, above Coming up; not in the New group shape, which has no Coming up. The join can say if a new group should show it.
- **G6** (default): **a note's look is its author's,** picked from the seven looks of `V2BdayCardOpen` by a hash of the author's id, as faces pick their colour. A friend's note looks the same while signing and on the card. A caller can pass a `look`.
- **G7** (default): **`AppAngles` are radians** (`Transform.rotate` takes radians), and the display style is `AppTextStyles.display`.
- **G8** (default): **the push kinds.** A tap opens Home until B and D set their targets (`PushTarget.location`). `PushTarget.planId` is read from `plan_id`. The heads-up and last call ring the bell (`needsYou`); the card and a friend's birthday today only tell. Their bell rows are left out (`inbox_row_reader.dart`) until a part gives their words; `inbox_words.dart` throws if one is ever asked.
- **G9** (default): **`LimitsRepository.birthdayNoteMaxLength()`** reads `birthday_note_max_length` from `app_config`, with its fake (200), so C's field and A's row agree without both touching the limits.

## Names added or changed

The four server functions and four push kinds above, in `docs/names.json`. No table yet (G3).

## For the other parts

Build on the head of `bday-1/groundwork`, the commit that adds this note.

| Name | File | Owner after G |
| --- | --- | --- |
| `BirthdayPlan`, `BirthdayNote`, `BirthdayCard`, `BirthdayFace`, `HomeBirthday` (`HeadsUp`, `LastCall`, `FriendToday`, `YourCard`) | `lib/features/birthday/birthday_models.dart` | G (say so in your note if you need a change) |
| `BirthdayRepository`, `BirthdayFailure`, `BirthdayProblem`, `birthdayProblemForCode` | `birthday_repository.dart`, `birthday_failure.dart` | A (the codes) |
| `NoBirthdayRepository` | `no_birthday_repository.dart` | A (removes it once wired) |
| `birthdayRepositoryProvider`, `homeBirthdaysProvider`, `openBirthdayPlansProvider`, `birthdayPlanProvider`, `birthdayNotesProvider`, `myBirthdayCardsProvider`, `birthdayCardOpenerProvider` | `birthday_providers.dart` | A (the wiring) |
| `BirthdayNoteTile(note, look)`, `BirthdayNoteLook` | `notes/` | G (C and D draw it; a change goes in your note and to the join) |
| `HomeBirthdaySlot(groupId, padding)` | `home/home_birthday_slot.dart` | G |
| `HomeHeadsUpCard`, `HomeLastCallCard`, `HomeFriendTodayCard` | `home/` | B |
| `HomeYourCardCard` | `home/home_your_card_card.dart` | E |
| `GroupCardRow(plan)`, `birthdayPlanRows` | `plan/` | B |
| `BirthdayCardOpener.open(context, planId, {fromWindow})` | `card/birthday_card_opener.dart` | D |
| `AppRoutes.birthdayPlan(tabRoot, planId)`, `birthdayPlanPattern`, `planIdParameter` | `lib/core/navigation/app_routes.dart` | B |
| `AppRoutes.birthdaySign(tabRoot, planId)`, `birthdaySignSegment` | the same | C |
| `PushKind.birthdayHeadsUp`, `birthdayLastCall`, `birthdayToday` targets | `lib/core/pushes/push_target.dart` | B |
| `PushKind.birthdayCard` target | the same | D |
| `BirthdayAmounts` (`envelopeMinHeight`, `confettiCount`) | `lib/core/theme/birthday_amounts.dart` | D adds its own |
| `LimitsRepository.birthdayNoteMaxLength()` | `lib/core/config/` | G |
| `FakeBirthdayRepository`, `BdayPeople`, `priyaPlan()`, `priyaNotesSoFar`, `priyaCardNotes`, `priyaCard()` | `test/support/fake_birthday_repository.dart` | G (add cases in your own test files) |

Notes for each part:

- **A.** Put `SupabaseBirthdayRepository` in `birthdayRepositoryProvider` and remove `NoBirthdayRepository` through `/prune` or say so in your note. Add `birthday_plans` and `birthday_card_notes` to `docs/names.json` with the spec rows (G3). Map your error codes in `birthdayProblemForCode`. The push data names the plan as `plan_id` and the group as `group_id`.
- **B.** The bell rows for the heads-up, last call and today: turn them on in `inbox_row_reader.dart` and give their words in `inbox_words.dart` and `inbox_item.dart` (`hasDay`). Set the three targets' `location`. The plan page reads `birthdayPlanRows`.
- **C.** The field's most characters is `ref.read(limitsRepositoryProvider).birthdayNoteMaxLength()`. Draw notes with `BirthdayNoteTile(note: note)`, so each looks its author's.
- **D.** `BirthdayCardOpener` is read through `birthdayCardOpenerProvider`. Set the card push's `location`, and its bell row as B does. The display style is `AppTextStyles.display`; the confetti's turn is `AppAngles.confettiTurn`.
- **E.** `dev` has the tour's gate shape: `AfterHomeShow.show(BuildContext context, AfterHomeDoor door)`. Add the envelope's one line to `afterHomeShowsProvider` in `after_home_providers.dart`, keeping the tour's. Home's card is `HomeYourCardCard(card)`, drawn by the slot from `YourCard`.
- **Strings.** Everyone adds to the end of `lib/l10n/app_en.arb`; the join keeps both sides. After `flutter gen-l10n`, check the generated header still has the `flutter_localizations` import and the three delegates.

## Known bugs and rough edges

None. Only the note is drawn, and nothing shows it yet.

## Done-when checks

- **Done when 16, shape only:** passed here. `test/features/birthday/birthday_seams_test.dart` covers the tokens and amounts, the empty repository, the fake's rules (signing, editing, the length, after the card is out, the birthday person), the note's looks, its turn, text size and screen reader line, the note at the largest text size on a small phone, Home's slot (no room when empty), the plan rows, the routes, the push kinds and their data, and the frame's strings. `birthday_note_tile_golden_test.dart` has its goldens, light and dark, at the usual and largest text size. No existing golden changed (`board_shots_test.dart` passed whole).

## Phone steps

None. Nothing changes on screen.

## Checks

On this branch, with Flutter 3.50.3 (CI's):

- `python3 scripts/check_all.py`: clean.
- `flutter analyze`: no issues.
- `flutter test test/features/birthday test/theme test/core/config test/core/pushes test/features/inbox test/features/home test/board_shots/board_shots_test.dart`: all passed. Two tests that list every push kind (`money_push_target_test.dart`, `inbox_birthday_test.dart`) now name the four new kinds.
- No pull request, so no CI here; A's pull request runs the full suite on GitHub.
