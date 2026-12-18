# Birthday piece 1 · Part C · Signing

Built Dec 18, 2026 on `bday-1/sign`, from `docs/sprints/bday-1-plan.md`, Part C, on the head of `bday-1/groundwork` (`ff2853c`). No pull request of its own: the join (`bday-1/card-join`) merges it into "Birthday 1 · The card".

The close folds this note into `docs/sprints/bday-1.md`.

## What was built

Builds 9, as `V2BdayCard`, `V2BdayCardSigned` and Motion 34 (`MotionSign`) draw them, light and dark, in `lib/features/birthday/sign/`:

- **Sign the group card** (`BirthdaySignScreen`, `BirthdaySignPage`): back reads "Priya's birthday"; "Sign Priya's card" and "Priya opens it on the day, Dec 15, and not before."; Your message, a note field (`AppTextField(note: true)`) that takes `birthday_note_max_length` characters and no more, counted as the server counts them, with no counter, as the chat box; "Signed so far · 4" over everyone's notes as tilted notes in two columns, oldest first, across then down (`SignNotes`, drawing G's `BirthdayNoteTile`); Sign the card pinned under them (`PinnedActionBody`), pressable once there are words and a connection.
- **Signed** (`SignedRow`): the field gives way to "You signed" with "You can change it until the card goes out on Dec 15." and Edit; "Signed so far · 5 of 7"; your note reads "You" with your face; "Still to sign: Alex and Tess. Rounds reminds them the day before.", everyone left in name order, all of them named.
- **Edit** brings the field back with your note, until the card goes out (`sendsAt`), then there is no Edit. A note can't be emptied once signed, and an unchanged note can't be sent. A friend who hasn't signed may still add a late note on the day.
- **Motion 34** (`SignButton`, `SignCrossfade`, `NoteLanding`): a `plum` ring grows from Sign the card and fades; the field and the button fade out, then "You signed" and a greyed "✓ Signed" fade in; the count follows one `durationFast` later; your note comes down `space-6`, turned back three `tilt-lg`, and settles into its tilt on `ease-settle` over `durationBase`. Words never change size. With Reduce Motion: no ring, the fast crossfade, and the note only fades in where it sits.
- **The route:** `birthdaySignRoute()` in `birthday_sign_route.dart`, the `sign` segment under the plan's path, pushed keeping the tab bar (Motion 10), and `birthdayTabRoot(location)`.
- **After a sign or an edit** it reads again `birthdayPlanProvider` and `birthdayNotesProvider` for the plan, and `openBirthdayPlansProvider` and `homeBirthdaysProvider` for its group, so B's tile, row and Home cards follow by themselves (`SignController`).
- **States:** the skeleton after the quiet wait, the error state with Try again, the way back for a plan you can't read ("This plan isn't open"), pull down to read again; toasts for a note that didn't go through (Retry) and an edit that reached the server after the card went out.

## What was left out, and why

- **The plan page, its Group card row and Home's last-call card** that open signing: Part B's. They push `AppRoutes.birthdaySign(tabRoot, planId)`.
- **Registering the route in `lib/core/navigation/app_tabs.dart`:** not C's file, and B registers the plan page's route there at the same time. See "For the other parts".
- **Board shots** with the tab bar: the join's (Decided 17). This part's goldens are the screen without the tab bar.

## Schema changes

None.

## Decisions made along the way

- **C1** (default, waiting on Caleb): **after signing, the button stays as a greyed "✓ Signed" until you leave the page,** as Motion 34 ends; opened again, the page is `V2BdayCardSigned`, with no button. The field gives way to the signed board's "You signed" row rather than the motion's older "Signed. You can change it until Dec 15." in the field, since `V2BdayCardSigned` (Dec 16) is the newer board.
- **C2** (default): **Back reads the plan's title, "Priya's birthday",** as both boards draw it. `AppRoutes.birthdaySign`'s comment says "Birthday plan"; the board wins. Before the plan is read it names the tab.
- **C3** (default): **editing keeps the board's Sign the card** on the button (Edit links to `V2BdayCard` on the board) and the signed list and "5 of 7" under the field. Saving an edit crossfades back to signed; your note changes in place, without landing again.
- **C4** (default, no board): **once the card has gone out, a signed note's row reads "Your note went out with the card."** with no Edit.
- **C5** (default, no board): **from the day before on, "Still to sign" drops "Rounds reminds them the day before."** (the reminder has gone or is going): "Still to sign: Alex and Tess." The day before counts from 24 hours before `sendsAt`.
- **C6** (default): **"Still to sign" comes from the group's members** (`crewGroupProvider`), less the birthday person and the notes' authors, since the plan model has no list of who is left. Until the group is read the line waits.
- **C7** (default): **before signing the heading reads "Signed so far · 4"** (no total), as `V2BdayCard` draws it, a new string beside G's "{count} of {total}"; with no notes yet there is no heading.
- **C8** (default): **Motion 34's two amounts with no token** (the ring starts at `scale(.2)` and `opacity: .5`) are in a new `lib/core/theme/sign_amounts.dart` (`SignAmounts`), imported where used rather than through `theme.dart` or G's `BirthdayAmounts`, which D adds to, so the join meets no conflict.
- **C9** (default): **G's `BirthdayNoteTile` gains one optional parameter, `shownName`,** for "You" under your own note, your face keeping your initial (`V2BdayCardSigned`). Every existing call is unchanged and its goldens are the same. D's thread was told and doesn't touch the file.
- **C10:** **no haptic** on signing (Decided 15).

## Names added or changed

No table, server function or push kind. New strings at the end of `lib/l10n/app_en.arb`, all `birthdaySign…`.

## For the other parts

- **The join:** nest `birthdaySignRoute()` (from `lib/features/birthday/sign/birthday_sign_route.dart`) under the plan page's `GoRoute` for `AppRoutes.birthdayPlanPattern` in each tab B registers it in (Crew, Home): `routes: [birthdaySignRoute()]`. B's thread was asked to leave room for it, or to say in its note that the join adds the line.
- **B:** the Group card row and Home's last-call Sign the card push `AppRoutes.birthdaySign(tabRoot, planId)` with `context.push`, so Back returns to what opened it.
- **Join, `birthday_note_tile.dart`:** C9's `shownName` is the only change; keep it if another part changes the file.
- **Strings:** C's are at the end of `app_en.arb`; keep both sides.

## Known bugs and rough edges

- At the largest text size the pushed top bar shows only its arrow, as on every pushed screen.
- The landing note follows the field's room as it changes height under it; on a phone it is a few points.

## Done-when checks

- **Done when 4, on the fake: passed.** `test/features/birthday/birthday_sign_test.dart`: matches `V2BdayCard` and `V2BdayCardSigned` (words, notes, count, Still to sign, You), plays Motion 34 (your note lands from above and settles, its words never change size; with Reduce Motion it only fades in where it sits), holds 200 characters and no more (emoji counted as one each), Edit works until the card goes out and not after, a signed note can't be emptied, a late note on the day, one press sends once, failures and the toasts, Back, the way back, Try again, and both states at the largest text size on a small phone. `birthday_sign_golden_test.dart` has the goldens, light and dark, at the usual size and the largest on a small phone.

## Phone steps

For the join's phone steps (a seeded plan from Part A):

1. Sign in as a friend of the seeded birthday person, open the plan from the Crew tile, tap the Group card row. See "Sign Priya's card", the field and the notes so far.
2. Type a message, tap Sign the card. See the ring, the field turn into "You signed", "Signed so far · N of M", your note drop in among the others, and the button turn to a greyed Signed. Go back and open it again: no button.
3. Tap Edit, change the words, tap Sign the card. See your note change; Back to the plan and its row says you signed.
4. Paste more than 200 characters: the field stops at 200.
5. With Reduce Motion on, sign on another test person: nothing drops or turns, it only fades.
6. With the phone's clock on the birthday: Edit is gone and the row reads "Your note went out with the card."

## Checks

On this branch, with Flutter 3.50.3 (CI's):

- `python3 scripts/check_all.py`: clean.
- `flutter analyze`: no issues.
- `flutter test test/features/birthday`: all 55 passed (C's 24 and 8 goldens, and G's, unchanged).
- No pull request, so no CI here; the join's pull request runs the full suite on GitHub.
