# Birthday 1 · Part D · The card

Built Dec 18, 2026 on `bday-1/card`, cut from the groundwork (`bday-1/groundwork`, ff2853c). No pull request of its own: the join merges it into "Birthday 1 · The card". From `docs/sprints/bday-1-plan.md`, Part D.

The close folds this note into the piece's note.

## What was built

- **Builds 13, the envelope** (`V2BdayEnvelope`, light and dark): `envelope_window.dart` and `envelope_drawing.dart`, in the Window (`showAppWindow`) over a blur. Cake and day in `overline` coral-ink ("TUESDAY, DEC 15"), "Happy birthday, Priya" in `title-1`, then one card in the deck: the drawn envelope on its panel (plum envelope, lavender flap, coral seal with the group's initial, the name on the pocket, confetti round it), "A card from The Usuals", "Seven friends signed it for you.", Open it (plum `button-lg` with its tap ring) and Later. With a place it says "1 OF 2" over the greeting and the date under it.
- **Builds 14, the card** (`V2BdayCardOpen`, `V2BdayCardThanks`, light and dark): `birthday_card_page.dart`, `card_hero.dart`, `card_sheet.dart`, `card_confetti.dart`. Full-screen plum: the X, the day, "Happy birthday," with the name in coral on its own line in `display`, confetti, "The Usuals signed a card for you.", then the notes on a `bg` sheet in two columns of G's tilted note, oldest first, the older half on the left. At the end: "That's everyone. The card stays on your profile." and Say thanks in crew chat. Opening it marks it opened, once.
- **Motion 49** (`MotionCardArrives`): `card_arrival.dart` (every step's timing, from `CardArrivesTiming` in `birthday_amounts.dart`) and `birthday_card_stage.dart`. The window rises; a beat later the envelope wobbles once; Open it: tap ring, seal goes, flap lifts, letter peeks, the window fades as the card rises, confetti falls, the greeting comes in, the sheet slides up, the notes land one by one. Reduce Motion: no wobble, turn or fall, the window crossfades into the card over `duration-fast`.
- **Builds 15, Say thanks**: closes the card, opens that group's crew chat over Home with "Thank you, everyone! I loved the card." in the box, and sends nothing.
- **Builds 23 for the envelope and card**: the envelope is a dialog named "A card from The Usuals", its drawing one image ("A sealed envelope from The Usuals, addressed to Priya"), the confetti hidden, the sheet a "Messages" container with the notes in order.
- **`BirthdayCardOpener.open`** (G's stub, filled): finds the card in today's cards, then in your cards; shows nothing for a plan that isn't yours or cards that can't be read.

## What was left out, and why

- **When the envelope comes up** (after-Home gate, return to the app, the push tap landing on Home) is Part E's. D only opens it when asked.
- **The card push's own row and target:** the plan's Decided 7 gives the card push no bell row, and its target already goes to Home in `push_target.dart`, so D didn't touch that file (B edits the same switch).

## Schema changes

None.

## Decisions made along the way

Each a default, waiting on Caleb.

- **D1. The seal is the board's:** a coral round seal with the group's first letter, not the group's photo mark. Builds 13 says "sealed with the group's mark"; `V2BdayEnvelope` draws the letter seal.
- **D2. Later is the board's:** a plain `headline` word in `text-muted`, a tap target's height, not the Window's usual second button.
- **D3. Opened from Home's card or the profile** (`fromWindow: true`), the envelope shows no "1 of 2" and plays the same motion.
- **D4. Say thanks shows only on a card from today.** An older card, opened from the profile, ends at the footnote.
- **D5. If marking it opened fails,** the card still opens; the next open tries again, since the card still reads unopened.
- **D6. If your own profile can't be read,** the greeting says "Happy birthday" with no name.
- **D7. The card's top stays put while it takes at most 60% of the screen** (`cardHeroMostShare`); at larger text the top and the notes scroll together, so nothing is cut off. No board draws this.
- **D8. Only the first seven notes land one by one** (`notesInTurn`); the rest come in with the seventh, so a long card doesn't keep you waiting.
- **D9. The draft reaches the chat through a small hook:** `ChatDraftOffers` (`lib/features/chat/chat_draft_offers.dart`, new) holds one draft per room; the chat body takes it once and the composer starts with it (`startWith`). Outside D's files, as the plan allowed ("add the smallest hook").
- **D10. `envelopeMinHeight` (160) is the envelope picture's least height,** re-documented in `birthday_amounts.dart`; the rest of the drawing's amounts are shares of its width, there too.
- **D11. The board's ease-out steps** (the tap ring, the seal, the card and its notes) use `ease-settle`; the flap's turn and the wobble use `ease-glide`.
- **D12. The greeting never breaks inside a word:** at the largest text sizes it shrinks whole (`WidestWordFits`), on the envelope and on the card.

## Names added or changed

No table or server function. Code names: `BirthdayCardStage`, `BirthdayCardPage`, `CardHero`, `CardSheet`, `CardConfetti`, `CardArrival`, `EnvelopeWindow`, `EnvelopeDrawing`, `ChatDraftOffers` / `chatDraftOffersProvider`; `ConfettiPiece`, `ConfettiShape`, `ConfettiTint`, `CardArrivesTiming` in `birthday_amounts.dart`. Strings: `birthdayCard*`, `birthdayEnvelope*`, `birthdayGreeting*` in `app_en.arb`.

## For the other parts

- **E and the join:** `open(context, planId, {fromWindow, place, rise})`. From the after-Home gate's cold start pass `place: (at: n, of: count)` when there are two or more, and `rise: false` when the gate has already blurred Home; Home's card and the profile pass `fromWindow: true`.
- **Icons:** D uses E's `AppIcons.cake` (e8f7cbe) and B's `AppIcons.chatSay` (b4617c1), both merged into this branch. D's own say icon (c532ccb) is reverted (e3adc89); keep the revert.
- **Files outside D's:** `lib/features/chat/chat_body.dart` and `chat_composer.dart` (the draft hook, a few lines each), `lib/l10n/app_en.arb` (appended at the end; keep every part's strings when merging).
- **G's seam test** `test/features/birthday/birthday_seams_test.dart` still opens the opener as a stub ("stubs until B and D"); with its empty fake it shows nothing and passes. The join can drop or retitle that test.
- **Blocked authors** are left off by the repository (`BirthdayCard.notes`, as G's model says); the card and its count use what it gives.
- **The push tap** lands on Home; the envelope then comes up by E's rule. Worth a look on the joined app.
- **The display font** is the app's bundled Bricolage Grotesque; tests don't load it by themselves, so `birthday_card_golden_test.dart` loads it from `design/system/fonts/`. The join's board shots need the same, best moved into `test/support/real_font.dart`.

## Known bugs and rough edges

- The cake and speech-bubble icons keep their size at the largest text sizes, as every `AppIcon` does.

## Done-when checks

- **9.** Motion 49 as its board, from the envelope and from the window; Reduce Motion's crossfade; text never changes size: **passed** on the fake, `test/features/birthday/card/birthday_card_test.dart` (the wobble, the flap and seal by `backFlapAt`, the run's length, text sizes through the run, Reduce Motion). Opened from Home's card or the profile: the same motion with `fromWindow`, tested; the call from those places is E's.
- **10.** The card as `V2BdayCardOpen` and `V2BdayCardThanks`, every note; Say thanks opens the crew chat with the box filled and sends nothing: **passed** on the fake, `birthday_card_test.dart` and `birthday_card_thanks_test.dart` (the whole app: Home, the envelope, Open it, Say thanks, the crew chat, nothing sent). Blocked authors: the repository's, not run here.
- **15 for D's boards:** screen reader and smallest phone at the largest text: **passed** on the fake, `birthday_card_test.dart`.
- Goldens: `birthday_card_golden_test.dart`, the envelope, the card and its end, light and dark, everyday phone and smallest phone at the largest text (12, in `test/features/birthday/card/goldens/`).

## Phone steps

The join's, once E shows the envelope: sign in as the person whose birthday it is (the join's seed), land on Home.

1. The envelope rises over a blurred Home and wobbles once. Check it against `V2BdayEnvelope`.
2. Tap Later. It goes; Home is as it was. Open it again from Home's card.
3. Tap Open it. The flap lifts, the card comes up on plum with confetti, the notes land one by one. Check against `V2BdayCardOpen`.
4. Scroll to the end. Check against `V2BdayCardThanks`. Tap Say thanks in crew chat.
5. The crew chat opens with "Thank you, everyone! I loved the card." in the box, not sent. Send it.
6. With Reduce Motion on, repeat 3: the envelope crossfades into the card, nothing turns or falls.
7. At the largest text size, repeat 1 to 4: nothing is cut off, no word breaks.

## Checks

- `python3 scripts/check_all.py`: clean.
- `flutter analyze`: no issues.
- `flutter test test/features/birthday test/features/chat test/core/widgets/app_icon_test.dart test/board_shots/board_shots_test.dart`: 742 passed. No existing golden changed.
- Database tests: not run (no schema).
