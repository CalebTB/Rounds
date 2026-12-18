# Birthday piece 1 · Part E · Where the card waits

Built Dec 18, 2026 on `bday-1/day`, from `docs/sprints/bday-1-plan.md`, Part E, on the groundwork's head `ff2853c`. No pull request of its own: the join merges it into "Birthday 1 · The card".

The close folds this note into `docs/sprints/bday-1.md`.

## What was built

- **When the envelope comes up (Builds 13, Done when 8).** `lib/features/birthday/day/`:
  - `BirthdayEnvelopes`: the one place both ways in ask. Due are the cards sent today (`cardsToday()`) whose envelope hasn't come up on this phone. `showDue` brings each up in turn through Part D's `BirthdayCardOpener.open(context, planId)`, waiting for one to close before the next (Decided 11), and remembers each as it rises (Decided 14). While envelopes are up nothing else asks.
  - `BirthdayEnvelopeShow`: the envelope as the after-Home gate's show at `order` 0, ahead of the tour's offer (10) and What's new (20). Its one line is in `after_home_providers.dart`, beside the tour's.
  - `BirthdayEnvelopeWatch`: every later landing on Home. The app coming back to the front, or a push tap or a link (`BroughtBack`), owes the envelope; it comes up once Home is the screen on top with nothing over it (the router's last match is Home and the root navigator can't pop).
  - `EnvelopeMemory` and `PrefsEnvelopeMemory`: per person, per plan, on the phone (`birthday_envelopes.<personId>`).
- **Home on your birthday (Builds 16, `V2BdayHomeDay`):** `HomeYourCardCard`, drawn by G's slot from `YourCard`. Open your card opens the card from the window (`fromWindow: true`).
- **Your Birthday cards (Builds 19, `V2BdayYouCards`, cards only; Done when 12):** `lib/features/you/you_birthday_cards.dart`, placed in `you_page.dart` under your birthday card. Rows open their card from the window.
- **The crew chat's line (Builds 17, `V2BdayCrewChatDay`):** `ChatLineBirthdayToday` in `chat_line.dart`, read from `data {line: 'birthday_today', plan_id, person_id, person_name}` as Part A writes it (agreed with A; `plan_id` is ignored), drawn as `BirthdayTodayMark`, the board's sunny pill with the cake. The crew chat card and anywhere else that words a line say "Priya’s birthday is today".
- **Icons:** `AppIcons.cake` and `AppIcons.cards`, in their own commit `e8f7cbe`, cut straight from `ff2853c`, so B and D (who also draw the cake) can build on the same commit. Both were told.
- **Strings:** nine, at the end of `app_en.arb`.

## What was left out, and why

- **"1 of 2" over the date, and the envelope already up at a cold start.** Part D adds `place: ({int at, int of})?` and `rise` to `BirthdayCardOpener.open` (agreed with D); G's stub has neither, so this branch can't pass them. **The join** changes the one call in `BirthdayEnvelopes.showDue` to pass `place: (at: i + 1, of: cards.length)` when there is more than one card, and passes `rise: door != AfterHomeDoor.coldStart` from `BirthdayEnvelopeShow.show` (which then needs to hand the door to `showDue`).
- Everything on the envelope and the card themselves: D's.

## Schema changes

None.

## Decisions made along the way

- **E1** (default): **what counts as a later landing on Home.** Coming back to the front, or a push tap or a link, owes the envelope. If that lands somewhere else, it stays owed until Home is reached. A tab switch on its own owes nothing, so the envelope never interrupts someone moving around the app, except as E2 says.
- **E2** (default): **the watch starts with the gate or with Home's card.** The gate's show starts it on a cold start or the first arrival after setup. When an open never went through the gate (it started on another screen), Home's card showing for the first time owes the envelope, since that is the first landing on Home.
- **E3:** **a cold start from the card push goes through the gate.** A push that opens the app from closed doesn't mark `BroughtBack`, and the card push lands on Home, so the gate's plain start brings the envelope up, ahead of the tour and What's new. D's target stays `AppRoutes.home` and D opens nothing from the tap (agreed with D), so it never comes up twice.
- **E4** (default): **the faces on Home's card are the shared `AppAvatarStack`: four faces at most**, the first signers, ringed in `plum`, with no "+N" since "7 messages" follows. The board draws five, overlapping a little more. The faces and "7 messages" are heard as one line ("7 friends signed it, 7 messages").
- **E5** (default): **a Birthday cards row's tile takes plum, mint, sunny, coral in turn,** newest first. The board draws plum then mint and doesn't say why. Rows are the shared `AppListRow`, which has `space-2` above and below its words where the board has `space-3`.
- **E6** (default): **the Birthday cards section sits under your birthday card, above How friends pay you,** takes no room with no cards, and is read again when the app comes back or the day turns, so today's card shows.
- **E7** (default): **the crew chat's line is its own sunny pill, not a grey line**, as the board draws it. It has no actor, so it counts as new for everyone, the birthday person too. Its bold part is found by its words (`birthdayPlanTitle` inside `chatLineBirthdayToday`); if a language ever words it apart, the line shows plain.
- **E8** (default): **the envelope memory is read through `envelopeMemoryProvider`, which defaults to the phone's preferences,** so `main.dart` is untouched. It is keyed by person and not cleared on sign-out (the next person keeps their own).
- **E9:** **`cardsToday()` is read on each cold start that lands on Home and each return to Home after the app comes back,** one small read. A failed read brings nothing up; Home's card still holds the card.
- **E10:** **files beyond those the plan names for E,** each the smallest change that the work needed: one case in `lib/features/chat/chat_line_words.dart` (the line's words; the switch is exhaustive), one row case in `lib/features/chat/chat_thread_view.dart` (drawing the line), the two icons in `lib/core/widgets/icons/app_icons.dart` and `assets/icons/`, and `lib/core/theme/birthday_day_amounts.dart` (the three icon sizes the boards draw) as its own file rather than in D's `birthday_amounts.dart`, so the two don't meet at the join.

## Names added or changed

No server names. `ChatLineBirthdayToday` reads the line kind `birthday_today` that Part A adds.

## For the join

- Pass `place` and `rise` to D's opener (above).
- Strings: E's nine keys are the last in `app_en.arb` on this branch; keep both sides, then `flutter gen-l10n` and check the generated header.
- Goldens for `V2BdayHomeDay`, `V2BdayYouCards` (Birthday cards section) and `V2BdayCrewChatDay`, light and dark, are the join's (Decided 17). No existing golden changed here: `board_shots_test.dart` passed whole.
- `HomeYourCardCard` reads `birthdayEnvelopeWatchProvider`, which reads the router: a board shot that draws it outside the app overrides that provider, as `test/features/birthday/day/day_kit.dart` does.

## Known bugs and rough edges

None known. On a real phone, check that the envelope comes up after a return to the app and after a card push tap while the app is in the background (the watch waits for the frame after the tap's move to Home).

## Done-when checks

- **Done when 8, on the fake:** `test/features/birthday/day/birthday_envelope_start_test.dart` starts the whole app: a plain cold start on the birthday brings the envelope up before a due What's new; two groups bring two, one after the other; coming back to the app doesn't bring it again; a card that came while away comes up on return to Home; returning to another screen waits for Home; a push tap and a cold start from the card push each bring it up once. `birthday_envelopes_test.dart` has the gate's line (the envelope takes the open ahead of a due What's new, which waits), the memory, and the turn-taking.
- **Done when 12 (the cards section), on the fake:** `birthday_day_screens_test.dart`: every card, newest first, its line, "Only you see your cards.", a row opens its card from the window, nothing with no cards.
- **Builds 16 and 17:** the same file covers Home's card (words, count, faces, Open your card) and the crew chat's line (reading the server's line, its words for everyone, its screen reader line). Each screen holds at the largest text size on a small phone, light and dark.

## Phone steps

For the close's phone steps: with Priya's seeded card, a plain start shows the envelope before anything else; Later, then leave and come back: no second envelope; a fresh card with the app in the background, then come back on Home: the envelope; the card push tapped from the background and from closed; two groups: two envelopes in turn; Home's card and the profile's Birthday cards open the card; the crew chat shows the sunny line for Priya and her friends.

## Checks

On this branch, with Flutter 3.50.3 (CI's):

- `python3 scripts/check_all.py`: clean.
- `flutter analyze`: no issues.
- `flutter test test/features/birthday test/core/after_home test/features/tour test/features/whats_new test/features/you test/features/chat test/features/home test/features/crew test/core/widgets/app_icon_test.dart test/board_shots/board_shots_test.dart`: all passed (36 new tests in `test/features/birthday/day/`).
- A trial merge with `dev` (PR 122, the tour offer 1.5 s after Home) merges cleanly, analyzes clean, and the tour's start tests, the gate's and E's pass on it.
