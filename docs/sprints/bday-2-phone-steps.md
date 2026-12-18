### Steps on real phones · Birthday piece 2

Birthday piece 2 ("The wishlist") gives everyone a short wishlist of links on their own profile, and lets friends open it from a birthday plan and claim a wish so nobody doubles up. The tests prove the access rules as every test person (`supabase/tests/wishlist_access_test.sql`), every screen on the fake and the board goldens. Caleb tried the joined app on an iPhone 17e simulator against the seeded local stack on Dec 18 before merging PR 127 (Sam's list, Priya's plan row and wishlist, Jordan seeing Taken with no name, Home's line). These steps are what only real phones, real links and real accounts can show.

A friend sees a wishlist only during a birthday plan (14 days before to 7 after), and the server decides when a plan opens, so the run needs a plan open on staging. The quickest way is to run it beside `bday-1-phone-steps.md`, with the same people and the same plan; section 7 lists what is quicker on the seeded local stack.

**Before you start**

1. A real iPhone and a real Android phone with a build of `dev` that has PR 127 in it, against staging.
2. The people and groups of `bday-1-phone-steps.md`: **Bea**, the birthday person, on the iPhone, in **Group 1** and **Group 2**; **Finn**, a friend in both groups, on the Android phone; **Gus**, a friend in Group 1 only.
3. Bea's plans are open: her birthday is set within the next 14 days and, as Finn, Home shows "Bea's birthday" (`bday-1-phone-steps.md` section 1). For the heads-up push's words (step 4.2), staging's `birthday_plan_min_app_version` is lowered as `bday-1-phone-steps.md` says under "Before you start".

**1. Your wishlist (Done when 1, 5).** As Bea, before her plans open or after, it doesn't matter.

1. Your profile: after How friends pay you (after Birthday cards when you have any), "YOUR WISHLIST", Add a link, and "Friends can claim one before your birthday. You never see who claimed what." Check against `V2BdayWishMine`, light and dark.
2. Add a link: copy a product's address from a shop's page in Safari, paste it, give it a name, Add link. The tile shows the name and the shop's site. Add one with no name: its tile shows the site (A1).
3. Tap a tile: "Change this link" opens with the link and name filled in (B1). Change the name, Save: the tile changes in place.
4. Tap a tile's cross: it goes at once, with no question and no Undo (an open question). With the phone in flight mode, remove another: it comes back with "Couldn't save your wishlist." and Retry.
5. Add links until there are ten: Add a link goes away.

**2. A friend's wishlist (Done when 3, 6).** As Finn, in Group 1.

1. Open Bea's birthday plan (Home's card, her Crew tile, or her profile). The Wishlist row reads "Wishlist" over "10 things · 0 taken" (`V2BdayPlan`). Before Bea has any wishes it reads "Bea hasn't added any yet.".
2. Open it: "Bea's wishlist", "Claim one so nobody doubles up. Bea never sees who claimed what.", each wish with Claim (`V2BdayWish`).
3. Tap a tile (not its button): the link opens in the browser. Come back to Rounds.
4. Claim one: Claim squeezes, the end turns into "You're getting this" with Undo (Motion 20), with a success tap you can feel. Back: the row reads "10 things · 1 taken".
5. Undo: it goes back to Claim, with a light tap. Claim it again.
6. With Reduce Motion on (iPhone: Settings, Accessibility, Motion), claim another: the end only fades.

**3. Taken, with no name (Done when 2, 3, 5).**

1. As Gus, in Group 1: the wish Finn claimed reads Taken, dimmed, with no name and no button. Claim a different one.
2. As Finn: Gus's reads Taken with no name; Finn's own still reads "You're getting this".
3. As Bea: Your wishlist looks exactly as it did in section 1, before, on and after the day. Nothing anywhere says a wish was claimed, and no push or bell row came (Decided 7).
4. As Finn and Gus at the same moment, claim the same open wish: one gets "You're getting this", the other sees it turn Taken with "Someone else claimed that one first.".

**4. Claims belong to the group (Done when 4, 7).**

1. As Finn, open Bea's plan in **Group 2** and its wishlist: everything Finn and Gus claimed in Group 1 reads Claim here.
2. Finn's Home card and the heads-up push (if it came after the gate was lowered) read "Sign the card, look at the wishlist or chip in on a gift. Bea can't see any of it." and "There's a card to sign and a wishlist to look at. Bea can't see any of it."; the bell row "Bea's birthday is in 2 weeks. There's a card to sign and a wishlist to look at." (Builds 7; see the open question on "chip in on a gift").

**5. Removing and leaving (Builds 8, A4).**

1. As Bea, remove the wish Gus claimed. As Gus: it is gone from the list, and nobody was told. A screen left open on it says "That one isn't on the list any more." when Claim or Undo is tapped.
2. As Gus, leave Group 1 (Group settings). As Finn: the wish Gus claimed in Group 1 reads Claim again. Have Gus join again with an invite.

**6. After the day, and the largest text (Done when 3, 8).**

1. The day after Bea's birthday, as Finn: the plan's row still reads "N things · M taken" (`V2BdayPlanAfter`), and the wishlist still claims and undoes, for 7 days (A3). After those 7 days the plan and its wishlist are gone.
2. On the smallest phone you have, at the largest text size, light and dark: Your wishlist, a friend's wishlist and the plan row. Nothing is cut off; "You're getting this" and Undo go on two lines in a narrow tile (B3). Check where Undo sits against the line above it (open question).
3. VoiceOver and TalkBack on a friend's wishlist: each tile reads the wish's name and site, then its state and button.

**7. Quicker on the seeded local stack** (`supabase db reset --local && scripts/seed_cases.sh`): Priya has five wishes on her open plan in The Usuals, with the Film camera claimed by Sam and the Cookbook by Marcus; Sam has three of his own (Wool socks, Card game, Grill set). Sign in as Sam or Jordan to run sections 1 to 3 without waiting for a plan to open. Group 2 (section 4) and the days after (section 6.1) need staging or the database tests.

**At the end:** put staging's birthday gate back as `bday-1-phone-steps.md` says.
