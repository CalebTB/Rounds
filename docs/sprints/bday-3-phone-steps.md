### Steps on real phones · Birthday piece 3

Birthday piece 3 ("The gift chip-in") lets one friend start a chip-in for one gift during a birthday plan; friends choose their own amount, pay the organiser through the organiser's pay links and mark it paid, and everyone in the plan sees who's in and what's left. Rounds never moves the money, and the birthday person never sees any of it. The tests prove the access rules as every test person (`supabase/tests/birthday_chip_in_test.sql`, `wishlist_chip_in_mark_test.sql`), every screen on the fake and the board goldens. Caleb tried the joined app on an iPhone 17e simulator against the seeded local stack on Dec 18 before merging PR 130. These steps are what only real phones, real pay apps and real accounts can show.

**These steps also cover the follow-up "Birthday 3 · The chip-in fills and pops"** (the amount on one line, the bar growing on every payment, the pop at the target). Run them on a build with that pull request in too; on a build of `dev` without it, the bar jumps to its new total (a known bug) and there is no pop, so steps 3.4 and 5 fail there.

A friend sees a chip-in only during a birthday plan (14 days before to 7 after), and the server decides when a plan opens, so the run needs a plan open on staging. The quickest way is to run it beside `bday-1-phone-steps.md` and `bday-2-phone-steps.md`, with the same people and the same plans; section 11 lists what is quicker on the seeded local stack.

**Before you start**

1. A real iPhone and a real Android phone with a build of `dev` that has PR 130 and the follow-up in it, against staging. Venmo and Cash App installed on at least one phone (signed in is enough; nothing needs to be sent).
2. The people and groups of `bday-1-phone-steps.md`: **Bea**, the birthday person, on the iPhone, in **Group 1** and **Group 2**; **Finn**, a friend in both groups, on the Android phone; **Gus**, a friend in Group 1 only.
3. Bea's plans are open: as Finn, Home shows "Bea's birthday" (`bday-1-phone-steps.md` section 1). The chip-in sends no push, so the birthday gate doesn't matter for these steps.
4. Finn has no pay links yet (Your profile, How friends pay you), for section 2.
5. For section 8, Bea has a wish on her wishlist (`bday-2-phone-steps.md` section 1) with a real shop link; copy that link.

**1. Starting a chip-in (Done when 1, 5; Builds 1, 2, 7).** As Finn, in Group 1.

1. Open Bea's birthday plan. Its rows read Group card, Wishlist, then Gift chip-in with "Start a chip-in" (`V2BdayPlan`).
2. Tap it: Start a chip-in slides in from the right as a full screen, as the group card and the wishlist do (Caleb, Dec 24), with Cancel in its top bar (B1), and reads The gift, "Link, if there is one", Target and "You're the organiser. Friends pay you with your pay links, and you buy the gift. Rounds never moves the money. Bea can't see this." Check against `V2BdayChipInNew`, light and dark.
3. Type "Stand mixer", paste Bea's wish link from "Before you start" 5, type 220 and tap Start the chip-in. The form slides away to the right and the chip-in is there behind it (`V2BdayChipIn`): "Finn's organising · <the shop's site>", $0 "of $220 · $220 to go" on one line, "Who's in · 0" with "Nobody has chipped in yet." (B10). Tap the organiser line: the shop's page opens (B6). Come back to Rounds.
4. **A long link:** start a chip-in in Group 2 with a long shop link (most product pages with tracking are over 100 characters; up to 2,000 is taken). It starts, and tapping the organiser line opens the right page. Then cancel Group 2's chip-in from the pencil. On a build with `fix/chip-in-web-links`, type `sms://5551234` as the link first: tapping Start the chip-in says "That isn't a web link. Copy it from the store's page." under the field, and nothing starts.
5. Back on the plan, the row reads "Stand mixer · $0 of $220 · You're organising" with an empty bar.
6. **A second start:** as Gus, on the same plan at about the same moment, tap Start a chip-in, fill it and tap Start: the first one opens with "Someone has just started one. Here it is." (If Finn's is already there, Gus's row simply shows it.)

**2. No pay links yet (Decided 4, B3).**

1. As Finn: the chip-in reads "Add your pay links so friends can pay you." Tap it: Edit profile opens (B3, the plan says Pay links). Don't add them yet.
2. As Gus, tap Chip in: the sheet reads "Finn hasn't added a way to be paid yet." with Your amount and Mark as paid, and no pay tiles. Close it without paying.
3. As Finn, add a Venmo, a Cash App and a Zelle link in Edit profile. Back on the chip-in, the line is gone.

**3. Chipping in (Done when 2; Builds 4).** As Gus.

1. Tap Chip in: "Chip in for the stand mixer", "Pay Finn, then mark it paid.", Your amount, Finn's pay tiles and Mark as paid (`V2BdayChipInPay`, light and dark).
2. Type 30. Tap Pay with Venmo: Venmo opens to pay Finn with $30.00 and the note "Gift chip-in" (B4). Don't send; come back to Rounds. Do the same with Cash App ($30.00). Tap Zelle: the handle is copied, with a toast.
3. Tap Mark as paid: the check plays (Motion 6) with a tap you can feel, then Done and Undo (B8). Tap Done.
4. **The bar grows** (Motion 33, the follow-up): as the sheet closes, the bar grows slowly from $0 to its new length, the amount and "of $220 · $190 to go" cross-fade on one line, "Who's in · 1" and Gus's tile rises in. It must grow, not jump.
5. Tap Change your part (B9): type 50, Mark as paid: the bar grows again from $30 to $50, Gus's tile keeps its place (A3). Then Take back your $50: the total goes back to $0 and Gus's tile goes.
6. Chip in $30 again. As Finn, the chip-in shows Gus's $30 at once on reopening.

**4. The organiser chips in (Builds 5).** As Finn.

1. Tap Chip in: Your amount and Mark as paid, with no pay tiles. Type 40, Mark as paid: the total reads $70 "of $220 · $150 to go", Finn's tile is in.

**5. Reaching the target, the pop (the follow-up; Decided 5).** As Gus, with the chip-in open.

1. Change your part so the total reaches exactly $220 (Gus's part $180). As the sheet closes the bar grows to the end, then swells and settles, the phone taps, and confetti bursts up out of the bar and fades behind the words. The line reads "$220 of $220" on one line. The words never change size.
2. Leave the chip-in and open it again: it opens full, with no pop. The plan's row reads "Stand mixer · $220 of $220 · Finn's organising" with a full bar, and no pop there either.
3. As Finn, chip in $20 more: the bar stays full and the line reads "$240 of $220" (Decided 5). No second pop.
4. With Reduce Motion on (iPhone: Settings, Accessibility, Motion; Android: Remove animations), take a part back below the target and chip in to it again: no growth, swell or confetti, only the fast crossfade of the numbers.

**6. Changing and cancelling (Decided 6, B7).**

1. As Finn, tap the pencil in the top bar: the form opens filled in. Change the target to 250 and save: the line follows ("of $250 · $10 to go").
2. Under the form, Cancel the chip-in is replaced by "Friends have chipped in, so it can't be cancelled now."
3. As Gus: there is no pencil.
4. In Group 2, as Finn: start a chip-in, chip in yourself, then open the pencil and tap Cancel the chip-in: it asks first, then the chip-in goes and the plan's row reads "Start a chip-in" again.

**7. Hidden from Bea, and away from Money (Done when 3, 4; Builds 6).**

1. As Bea, before, on and after the day: nothing about the chip-in shows anywhere: Home, Crew, her profile, the bell, the crew chat, Money. No push came.
2. As Finn and Gus: the Money tab, balances and every event's costs show nothing about the chip-in, and nobody owes anybody for it.

**8. The chip-in's mark on a wish (Done when 6; Builds 8).** As Gus, in Group 1.

1. Open Bea's plan, then Wishlist: the wish with the chip-in's link reads "The group's chip-in" in place of Claim (`V2BdayWish`), and the Wishlist row's "taken" doesn't count it (C5).
2. Tap "The group's chip-in": the chip-in opens over the plan (C4). Back returns to the wishlist.
3. As Finn, open the pencil and type the same link without "https://" or "www.": the mark stays (Decided 8, C2). Clear the link and save: Bea's wish reads Claim again. Put the link back.
4. As Finn in Group 2 (no chip-in there): the same wish reads Claim.

**9. After the day (Done when 5; Decided 9).**

1. The day after Bea's birthday, as Finn: the plan's row still reads "Stand mixer · $240 of $250 · You're organising" (`V2BdayPlanAfter`), and a friend can still chip in and mark paid for the plan's 7 days after (A2). After those 7 days the plan and its chip-in are gone.

**10. The largest text, dark, and screen readers (Done when 7).**

1. On the smallest phone you have, at the largest text size, light and dark: the plan's row, Start a chip-in, the chip-in, the Chip in sheet and the wish's mark. Nothing is cut off; the amount and its line wrap under each other only when they don't fit.
2. VoiceOver and TalkBack on the chip-in and the sheet: the amount, the line and each tile read in order; the wish's mark reads "The group's chip-in for Stand mixer. Opens the chip-in."

**11. Quicker on the seeded local stack** (`supabase db reset --local && scripts/seed_cases.sh`): Sam organises a stand mixer in Priya's open plan in The Usuals, $220, with Sam, Marcus, Dana, Leo and Nina in for $140, and Sam has pay links (A8); its link is Priya's Stand mixer wish, so that wish reads "The group's chip-in". Sign in as Jordan or Alex (not in yet) to run sections 3 and 5 without waiting for a plan to open: a part of $80 reaches the target and plays the pop. Sign in as Sam for sections 4 and 6.1 to 6.3. Priya can't sign in there; sections 2, 7.1, 8.4 and 9 need staging or the database tests.

**At the end:** if the birthday gate was lowered for `bday-1-phone-steps.md`, put it back as that file says.
