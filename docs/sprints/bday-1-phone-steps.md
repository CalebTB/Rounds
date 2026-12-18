### Steps on real phones · Birthday piece 1

Birthday piece 1 ("The card") opens a secret plan two weeks before a friend's birthday, lets friends sign one card, and gives the birthday person the card on the day: an envelope over Home, the plum card (Motion 49), a card on Home all day and a Birthday cards section on their profile. The tests prove the access rules, the job's timing in several zones, every screen on the fake and the board goldens. Caleb walked the joined app on an iPhone simulator against the seeded local stack on Dec 18 before merging PR 125 ("works"). These steps are what only real phones, real pushes and a real night can show.

The server decides the day, so a phone's clock can't move it on staging. The run takes two days: the first evening sets things up, and the card goes out at the birthday person's midnight. Section 9 lists what is quicker on the seeded local stack.

**Before you start**

1. A real iPhone and a real Android phone with a build of `dev` that has PRs 124 and 125 in it, against staging. Notifications allowed on both.
2. **The version gate.** A build of `dev` says it is 1.5.1, below `birthday_plan_min_app_version` ("1.7.0"), so staging treats it as an older Rounds: no heads-up, last call or day's push, and the birthday person's push says "Update Rounds to open it". For sections 1 to 7, in staging's SQL editor: `update app_config set value = '"1.5.1"' where key = 'birthday_plan_min_app_version';`. Section 8 raises it, and the end puts it back.
3. Three accounts (new sign-ups work) and two groups:
   - **Bea**, the birthday person, on the iPhone. In two groups: **Group 1** and **Group 2**.
   - **Finn**, a friend in both groups, on the Android phone.
   - **Gus**, a friend in Group 1 only. Sign him in on whichever phone is free when a step names him (signing out and in is fine), or a simulator.
4. All three have opened the app once on their phone since the build, so staging knows each phone's zone and version. The steps assume one time zone for all three; Bea's midnight and 9 AM are the ones that count.

**1. The plan opens (Done when 1, 3, 13).** Day 1, any time.

1. As Bea: Your profile, set your birthday to the date 14 days from today.
2. Within about 15 minutes, as Finn: Home shows "Bea's birthday" above Coming up with the date line and Open the birthday plan, and Coming up no longer lists Bea's birthday. Check against `V2BdayHome`.
3. Finn gets the heads-up push, "Bea's birthday is in 2 weeks", "There's a card to sign. Bea can't see any of it.": at once if it is already past 9 AM, else at 9 AM. The bell has its row; each opens the plan. Gus gets the same in Group 1.
4. As Bea: nothing has changed anywhere. Home, Crew, your profile, the bell and the crew chat look as they did, and no push came.
5. As Finn, Crew tab: Bea's tile has the gift mark and reads "Sign the card" (`V2BdayCrew`); it opens the plan, and Back returns to Crew. Bea's profile: Open the birthday plan and "Bea can't see the plan." (`V2BdayMember`); Back from the plan reads "Bea".
6. The plan page (`V2BdayPlan`, Group card row only): "Bea's birthday", the day and "in 2 weeks", "Everyone in Group 1 can see this page except Bea.", and the Group card row. Motion 10 in and out.

**2. Signing (Done when 4).** As Finn, in Group 1 and then Group 2.

1. The Group card row opens "Sign Bea's card". Type a message, tap Sign the card: the plum ring, the field turns into "You signed", your note drops in and settles in its tilt, "Signed so far · 1 of 2" (Motion 34; `V2BdayCardSigned`). Back, then open it again: no button, Edit is there.
2. Edit, change the words, Sign the card: your note changes in place. Back: the row says you signed; the Crew tile now counts down again, keeping the gift mark.
3. Paste more than 200 characters: the field stops at 200. Empty the field: Sign the card can't be pressed.
4. Leave Gus unsigned in Group 1 for now.

**3. The day before (Done when 5, 13).** Still day 1, in the evening.

1. As Bea: change your birthday to tomorrow. The plans move with it (no new heads-up).
2. As Gus (hasn't signed): within about 15 minutes, the last call push "Bea's card goes out tomorrow", "1 of 2 have signed. Add yours before it goes." (it goes from 9 AM, so at once in the evening), its bell row, and Home's last call card with Finn's face, "1 of 2 have signed. You haven't yet.", Sign the card and Open the birthday plan (`V2BdayHomeLast`). Sign the card opens signing. Don't sign.
3. As Finn (signed): no last call push; Home still shows the heads-up card.

**4. On the day, the birthday person (Done when 6 to 10, 12).** Day 2.

1. Before 9 AM, on Bea's phone, mute Group 1. (Leave Birthdays on: with it off, friends get no day's push and the crew chat no line, Part A's A2. Section 8 turns it off.)
2. At 9 AM Bea gets "Happy birthday, Bea", "Group 1 signed a card for you. Open it." even so (and the same for Group 2, if it is a separate push). The phone's own Do Not Disturb still wins.
3. Tap it with Rounds in the background: Home, then the envelope rises over a blurred Home and wobbles once: "1 OF 2" over the greeting, the date under it, the coral seal, "A card from Group 1" (`V2BdayEnvelope`; Decided 11's "1 of 2" isn't drawn, so judge its spacing). Nothing else (What's new, the tour) comes first.
4. Tap Later: the second envelope rises, "2 OF 2". Later again. Home shows "Today · your birthday", "A card from Group 1", the faces, the count and Open your card, one card per group, and Coming up has no "Your birthday · today" row (`V2BdayHomeDay`).
5. Quit Rounds and open it again, then send it to the background and back: no envelope either time.
6. Open your card from Home: Motion 49 from the window, the plum card, "Happy birthday, Bea" in the big display type, confetti, the notes landing (`V2BdayCardOpen`). Scroll to the end: "That's everyone. The card stays on your profile." and Say thanks in crew chat (`V2BdayCardThanks`).
7. Say thanks: the card closes and Group 1's crew chat opens with "Thank you, everyone! I loved the card." in the box, not sent. Change it if you like and send it.
8. The crew chat shows the sunny "Bea's birthday is today" line (`V2BdayCrewChatDay`) in both groups.
9. Your profile: Birthday cards lists both cards, newest first, "Group 1 · <today> · N messages", "Only you see your cards." (`V2BdayYouCards`). A row opens its card.
10. Unmute Group 1.

**5. On the day, friends (Done when 6, 11).**

1. As Finn, at 9 AM: "It's Bea's birthday", "The card went out with N messages. Say happy birthday in crew chat." The push and its bell row open the crew chat.
2. Home: "Today", "Bea's birthday", "The card went out with N messages. Bea opened it at <time>." once Bea has opened it, and only the first sentence before (`V2BdayHomeToday`). Say happy birthday opens the crew chat; Open the birthday plan opens the plan.
3. **A late note:** as Gus, sign Group 1's card now. Bea gets no second push. As Bea, open the card from your profile: Gus's note is on it, and the count went up.
4. As Finn: the signed row reads "Your note went out with the card." with no Edit.

**6. After the day (Done when 12, 13).** Day 3 or later.

1. As Finn: the Crew tile and Home are back to normal. Bea's profile still has Open the birthday plan: "<day> · 1 day ago", "The card went out on the day. This plan stays open from Bea's profile until <day + 7>.", "Sent with N messages · Bea opened it" (`V2BdayPlanAfter`).
2. Eight days after the birthday, the button is gone.
3. As Bea: the cards stay on your profile.

**7. Reduce Motion, screen readers, text size, dark (Done when 9, 15).** Any time, on the plan, signing (a new birthday, or Group 2 before the day), the envelope and the card:

1. Reduce Motion on: signing only fades, nothing drops or turns; the envelope crossfades into the card, no wobble, nothing falls.
2. VoiceOver on the iPhone, TalkBack on Android: a note reads "Finn: <words>"; the envelope is a dialog named "A card from Group 1"; the Crew tile's gift mark reads "Birthday plan open"; the confetti is silent.
3. The largest text size on the smallest phone you have: nothing is cut off and no word breaks on Home's cards, the plan, signing, the envelope, the card and the Birthday cards section.
4. Dark mode: walk sections 1 to 4 against the boards' dark twins.

**8. An older Rounds (Done when 7, 14).** Needs another birthday; a week later is fine, or reuse Bea after her plan closes by setting a new date.

1. In staging's SQL editor, set the gate above the build: `update app_config set value = '"9.0.0"' where key = 'birthday_plan_min_app_version';`
2. Set Bea's birthday to 7 days from today. From 9 AM, Finn gets the old week-ahead push ("Bea's birthday is a week from today") and no heads-up.
3. Set Bea's birthday to tomorrow and have Finn sign. Before 9 AM next morning Bea turns Birthdays off in Settings. At 9 AM her push still comes, reading "Group 1 signed a card for you. Update Rounds to open it." Finn gets no day's push (older Rounds), and the crew chat gets no "Bea's birthday is today" line (Birthdays off). Turn Birthdays back on.
4. Put the gate back: `update app_config set value = '"1.7.0"' where key = 'birthday_plan_min_app_version';` (or the version release prep picks).

**9. Edges (Done when 13).** Optional on staging; the database tests cover each.

1. Someone who joins Group 1 during the two weeks sees the plan on Home, with no push.
2. If Bea leaves Group 1 before the day, Group 1's plan goes for everyone.
3. A friend who leaves keeps their note on the card.

**Quicker on the seeded local stack.** `scripts/seed_cases.sh` makes Priya's plan open six days out in The Usuals (Sam, Marcus and Dana signed; Jordan and Alex not) and Jordan's card waiting today. On a simulator or a phone on the Mac's stack: sign in as Jordan for the envelope and card, as Sam or Alex for Priya's plan. Pushes need a real phone on staging.

**When you're done:** put the gate back (section 8, step 4) if you haven't, and mark the piece done once its "Done when" list holds.
