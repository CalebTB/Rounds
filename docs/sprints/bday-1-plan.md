# Birthday piece 1 · The card · the plan

**Approved by Caleb on Dec 17, 2026** ("approved" in the thread "Plan the Birthday autopilot build", 12:09 AM Central), with the Decided list as written.

Written on Dec 16, 2026 (about 7 PM Central), in the thread "Plan the Birthday autopilot build", from the Notion page "Birthday autopilot deep dive" (https://app.notion.com/p/439f662d69e381cca754c5c5f82d2d23), which Caleb approved with its boards, Motion 49 and every default on Dec 16 at 6:30 PM Central ("approved then"); the canvas **Rounds · Birthdays** (https://claude.ai/artifact/9Sd4DzpPUN3GwMS2qmAPG3, Planned and Motion pages, version `1797467484-3a8d`); Sprint 23 in `docs/plan/sprint-plan.md`; and the repo on `dev` at `1df9281` (Sprint 18 Part A merged, PR 90). Changes Caleb asked for since the Sprint 23 entry:

- Dec 16, 6 PM: start from tapping a friend's birthday near the crew chat; show how the card pops up for friends and how the birthday person receives it. Twelve new boards, light and dark, drawn for that.
- Dec 16, 6:18 PM: the end of the card is drawn in the style of "The card, opened on the day" (`V2BdayCardThanks`).
- Dec 16, 6:29 PM: **Motion 49 · The card arrives and opens replaces Motion 27** as the one card motion. Motion 27 is not built.
- Dec 14, 10:52 PM: parts are built side by side (the Chat 4 to 6 pattern).
- The deep dive ships Birthday autopilot in three pieces instead of one Sprint 23: `bday-1` the card (this plan), `bday-2` the wishlist, `bday-3` the gift chip-in.

**What it depends on.**

- **PR 118 (Sprint 18 Part D, open) goes first.** It makes a profile's birthday optional in the app and changes files this piece builds on: `lib/features/crew/next_birthday.dart`, `crew_group.dart`, `lib/features/member/member_page.dart`, `lib/features/you/you_page.dart`, `lib/core/navigation/app_routes.dart`, and the Crew and You goldens. **Part G is cut from `dev` after PR 118 is merged**, so no part builds on unmerged work or fights it over those files. A profile with no birthday never gets a plan (Builds 1). PRs 116 and 117 (Sprint 18 Parts C and B) are `web/`, `functions/` and `tool/` for the site only, and don't meet this piece.
- **The tour (`tour-1`) is not approved yet** and shares the after-Home gate (`lib/core/after_home/`). Its Part G plans to change `AfterHomeShow.show` to take an `AfterHomeDoor`. The envelope joins the gate as a show with `order` 0, ahead of the tour's 10 and What's new's 20. Part E uses whichever `AfterHomeShow` signature is in `dev` when it starts; if `tour-1` lands in between, the join adapts the one method. Both add one line to `after_home_providers.dart`; the second to merge keeps both.
- **1.6.0:** not aimed at it. 1.6.0's release prep is already under way (the 1.6 launch checklist in Notion). `bday-1` goes out in the release after it once Caleb has checked it on phones. Its What's new card is that release's prep's call.
- **`bday-2` and `bday-3`** (plans beside this one) need this piece's server part merged into `dev`, for the plan table. Once Part A is merged they can be built at the same time as this piece's screen parts.

## The piece

**Goal:** two weeks before a friend's birthday, Rounds opens a secret birthday plan for everyone in the group but them. Friends sign one group card. On the day the birthday person gets the card: an envelope over Home that opens into the plum card with every note, a card that waits on Home all day, and a home for their cards on their profile. Friends see that it went out and when it was opened, and say happy birthday in the crew chat.

**Needs first:**

1. This plan approved. Approving it says yes to the "Design:" commit in Part G, which copies the twelve new boards (light and dark) and Motion 49 into `design/`, adds the tilt, confetti-turn and display tokens to `design/tokens.json` (Appendix A), and marks Motion 27 replaced; to the `docs/SOURCES.md` row for the Birthdays canvas; and to the spec rows for the two new tables (Part A, labelled "Caleb's edit", as Sprint 17's were).
2. PR 118 (Sprint 18 Part D) merged into `dev`. Pushes that always get through (`notify-1`), the Window (What's new), the after-Home gate and the crew chat are already there.

**Screens** (as `design/INDEX.md` will list them under "Birthday piece 1 · The card", each with its dark twin `Dark…`):

| Screen | Board | Who sees it |
| --- | --- | --- |
| Crew tab, a birthday plan open | `V2BdayCrew` | Friends |
| A friend's profile, a birthday plan open | `V2BdayMember` | Friends |
| Home, a birthday two weeks out | `V2BdayHome` (Dec 6) | Friends |
| The pushes: heads-up, and the card push | `V2BdayPush` (Dec 6) | Friends, then the birthday person |
| Birthday plan, the Group card row only | `V2BdayPlan` (Dec 6) | Friends |
| Sign the group card | `V2BdayCard` (Dec 6) | Friends |
| Sign the group card, signed | `V2BdayCardSigned` | Friends |
| Home, the day before, not signed | `V2BdayHomeLast` | Friends who haven't signed |
| More pushes: last call, friends on the day, an older Rounds | `V2BdayPushMore` | Both |
| Your birthday, the card arrives | `V2BdayEnvelope` | The birthday person |
| Home on your birthday | `V2BdayHomeDay` | The birthday person |
| The card, opened on the day | `V2BdayCardOpen` (Dec 6) | The birthday person |
| The card, at the end | `V2BdayCardThanks` | The birthday person |
| Crew chat on your birthday | `V2BdayCrewChatDay` | Everyone |
| Home on a friend's birthday | `V2BdayHomeToday` | Friends |
| Your profile, the Birthday cards section | `V2BdayYouCards` (cards only) | The birthday person |
| Birthday plan, after the day | `V2BdayPlanAfter` (Group card row only) | Friends |

The wishlist and chip-in rows on `V2BdayPlan` and `V2BdayPlanAfter`, and "Your wishlist" on `V2BdayYouCards`, are `bday-2` and `bday-3`.

**Builds**

*The plan*

1. **One birthday plan per person per group** (Dec 6), opened by the server by itself 14 days ahead, at midnight in the birthday person's time zone (the zone of their latest phone, else UTC, as today's birthday push reads it). Nobody can start one early. A group of one, a profile with no birthday and a deleted account get none.
2. **Hidden by the server.** The birthday person can't read their plan, its notes or who has signed, before or after the day. Only the card and its notes open to them, once it has gone out. The app never relies on leaving things out.
3. **The plan's life:** open for 14 days; on the day the card goes out at midnight in the birthday person's zone and notes already written can no longer be edited; friends who haven't signed may still add a note that day ("late notes", which join the card with no second push); the plan stays open from the birthday person's profile for 7 days after, then closes. A plan closes for good; next year opens a new one.
4. **Edges:** someone who joins in the two weeks sees the plan, with no heads-up push; if the birthday person leaves the group or deletes their account, the plan and its notes are dropped; a friend who leaves keeps their note on the card; a birthday that changes moves the plan (dropped if the new day has already passed); Feb 29 falls on Feb 28 in other years, as today's push does.

*Before the day (friends)*

5. **The Crew tab** (`V2BdayCrew`): a birthday with an open plan keeps its tile in the Birthdays strip under the crew chat card, gains the gift mark, and its line reads "Sign the card" until you have signed, then the day as the other tiles do. The tile opens the plan instead of the profile. Your own tile never changes.
6. **A friend's profile** (`V2BdayMember`): under their birthday card, "Open the birthday plan" and the line "Priya can't see the plan." while the plan is open, through the 7 days after.
7. **Home** (`V2BdayHome`): a card for each open plan, soonest first, above Coming up, from the plan's opening until the day: the date line, "Priya's birthday", the board's line, and Open the birthday plan. While it shows, Coming up's birthday row leaves that birthday out. The day before, someone who hasn't signed sees `V2BdayHomeLast` instead: "Priya's card goes out tomorrow", the signers' faces, "5 of 7 have signed. You haven't yet.", Sign the card and Open the birthday plan.
8. **The plan page** (`V2BdayPlan`, Group card row): "Priya's birthday", the day and how far off, "Everyone in The Usuals can see this page except Priya.", and the Group card row with how many have signed and whether you have. The row opens signing. Motion 10 in and out.
9. **Signing** (`V2BdayCard`, `V2BdayCardSigned`): one note each, up to 200 characters, with everyone's notes so far as tilted notes beneath. Sign the card plays Motion 34. Signed shows your note with Edit, "You can change it until the card goes out on Dec 15.", "Signed so far · 5 of 7", the notes, and "Still to sign: Alex and Tess. Rounds reminds them the day before." Edit changes the note until the card goes out. A note can't be emptied once signed.
10. **The pushes before the day** (`V2BdayPush`, `V2BdayPushMore`), each with a bell row, each opening the plan:
    - The heads-up, at the first 9 AM in each friend's own zone at or after the plan opens: "Priya's birthday is in 2 weeks", "There's a card to sign and a wishlist to look at. Priya can't see any of it." (words per Decided 9 until `bday-2` ships).
    - The last call, at 9 AM in each friend's zone on the day before, once, only to those who haven't signed: "Priya's card goes out tomorrow", "5 of 7 have signed. Add yours before it goes."
    - Both follow the Birthdays switch and the group's mute. Neither ever reaches the birthday person.

*On the day*

11. **The card goes out** at midnight in the birthday person's zone, if anyone has signed. If nobody has, there is no card and no card push; if the first note comes later that day, the card goes out then.
12. **The card push** to the birthday person at 9 AM in their zone (or when a late first note sends the card, if after 9 AM): "Happy birthday, Priya", "The Usuals signed a card for you. Open it." It is on the always list: it gets through the group's mute and the Birthdays switch (not the phone's own settings). A phone below the version that can open the card gets "The Usuals signed a card for you. Update Rounds to open it." Tapping it opens Home with the envelope up.
13. **The envelope** (`V2BdayEnvelope`, Motion 49): Home blurs behind the Window (What's new's component), "Tuesday, Dec 15", "Happy birthday, Priya", an envelope sealed with the group's mark, "A card from The Usuals", "Seven friends signed it for you.", Open it and Later. It comes up the first time that day the birthday person lands on Home with nothing over it: a plain start (through the after-Home gate, ahead of the tour and What's new), a return to the app, or a tap on the card push. In two groups, one envelope each, one after the other, "1 of 2" then "2 of 2" over the date. Later drops the window and leaves the card on Home.
14. **The card** (`V2BdayCardOpen`, `V2BdayCardThanks`): Open it plays Motion 49 to the full-screen plum card, "Happy birthday, Priya" in the display style, confetti, "The Usuals signed a card for you.", then every note as a tinted, tilted note, oldest first. At the end: "That's everyone. The card stays on your profile." and Say thanks in crew chat. Notes from anyone the birthday person has blocked are left off, and the count leaves them out too. Opening the card tells the server it was opened.
15. **Say thanks** closes the card and pushes that group's crew chat in (Motion 10), with the message box filled with "Thank you, everyone! I loved the card." The birthday person presses send (Motion 21).
16. **Home on your birthday** (`V2BdayHomeDay`): all day, above Coming up, "Today · your birthday", "A card from The Usuals", the signers' faces, "7 messages" and Open your card, which plays Motion 49 from the window. One card per group.
17. **The crew chat line** (`V2BdayCrewChatDay`, Motion 45's grey line): at 9 AM in the birthday person's zone, "Priya's birthday is today" in that group's crew chat, for everyone, whether or not anyone signed. It is the only birthday item in the crew chat. An older Rounds that doesn't know the line leaves it out, as it does every line it doesn't know.
18. **Friends on the day** (`V2BdayHomeToday`, `V2BdayPushMore`): Home shows "Today", "Priya's birthday", "The card went out with 7 messages. Priya opened it at 9:14 AM." (before she opens it, only the first sentence; with no card, neither), Say happy birthday, which opens the crew chat, and Open the birthday plan. The friends' push at 9 AM in each friend's own zone: "It's Priya's birthday", "The card went out with 7 messages. Say happy birthday in crew chat." (the first sentence left out when no card went), following the Birthdays switch and the group's mute; it opens the crew chat.

*After*

19. **Your birthday cards** (`V2BdayYouCards`, the Birthday cards section): on your own profile, under your birthday, every card you have received, newest first, "The Usuals · Dec 15, 2026 · 7 messages", and "Only you see your cards." A card opens with Motion 49 from the window. Cards stay while your account does, with the group's name as it was, even if you leave the group.
20. **The plan after the day** (`V2BdayPlanAfter`, Group card row): "Tuesday, Dec 15 · 2 days ago", "The card went out on the day. This plan stays open from Priya's profile until Dec 22.", and "Sent with 7 messages · Priya opened it". Reached from her profile for the 7 days; the Crew tile and Home cards go back to normal the day after.

*Everywhere*

21. **The week-ahead birthday push gives way.** Today's `birthday` push ("Priya's birthday is a week from today") stops for anyone whose phone can open the plan; the heads-up, last call and the day's push replace it. A friend on an older Rounds keeps the week-ahead push and gets none of the new ones.
22. **The tokens:** the tilt (`tilt-sm` 1°, `tilt-md` 1.5°, `tilt-lg` 2°), `confetti-turn` 45° and the `display` text style (Bricolage Grotesque 56/56, 800, -0.03em, optical size 56) go into `design/tokens.json` and the generated theme (Appendix A). Text in a tilted note doesn't change size; the display greeting grows with the text size like every other style.
23. **Screen readers:** a tilted note reads "Jordan: Happy birthday, P. Cake's on us."; the envelope is a dialog named "A card from The Usuals"; the gift mark on a Crew tile reads "Birthday plan open"; the confetti is hidden from them.
24. **Test people:** the seeded local stack gets a plan open for one test person's birthday, with notes from some of the others, and a card already sent to another test person whose birthday is the seed's day, so "Sign in as" reaches both sides without waiting for a date.

**Tables** (names into `docs/names.json` with Part A):

- `birthday_plans`: one per birthday person, group and birthday: the group, the person, the birthday's date that year, the zone it runs in, when it opens, sends and closes, when the card went out and when the birthday person opened it.
- `birthday_card_notes`: one per plan and signer: the note, when written and last changed.
- No change to an existing table's columns. `notifications.kind` gains four kinds; `group_messages`' system line gains `birthday_today`; `app_config` gains its keys (Decided 5).

**Server functions** (names agreed in Part G, written by Part A): `sign_birthday_card` (add or change your note), `open_birthday_card` (the birthday person opened it), `birthday_cards` (the cards sent to you, with their notes, less blocked authors), and the scheduled `queue_birthday_plans` (opens plans, writes the heads-up, last call, card push, crew chat line and friends' push, sends the card, closes plans), run every 15 minutes on `pg_cron` like `queue_birthday_pushes`. Friends read the plan and its notes through row-level security.

**Push kinds:** `birthday_heads_up`, `birthday_last_call`, `birthday_card`, `birthday_today`. `birthday` (week ahead) stays for older phones.

**Motions:** Motion 10 · Screen transitions and sheets, Motion 34 · Signing the card, **Motion 49 · The card arrives and opens** (new; replaces Motion 27), Motion 45's grey line, Motion 21 · Send for Say thanks, and Home's own arrival (Motion 25 or 26) for Home's cards.

**Not yet:** the wishlist (`bday-2`) and the gift chip-in (`bday-3`), including their rows on the plan and "Your wishlist" on your profile; a secret plan chat; photos or stickers in the card; starting a plan early or by hand; a plan for a group of one or a one-off; changing the 14 days; affiliate links; any hint to the birthday person before the day.

**Done when**

1. With the clock set 14 days before a test person's birthday, the plan opens at midnight in their zone, and each friend gets the heads-up push and bell row at 9 AM in their own zone. The birthday person gets nothing and sees nothing changed anywhere: Crew, Home, their profile, the bell, the crew chat.
2. The access tests prove, as each of the seven test people, that the birthday person can't read their plan, its notes or who signed before the day, nor the plan after it; that friends can read and sign only plans of groups they are active in; that a note can be written only by its signer, changed only until the card goes out, and that the birthday person reads the card only once it has gone out, without notes from people they blocked.
3. The Crew tile, the profile button and the Home card each open the plan, light and dark, as `V2BdayCrew`, `V2BdayMember`, `V2BdayHome` and `V2BdayPlan` (Group card row) draw them.
4. Signing matches `V2BdayCard` and `V2BdayCardSigned`, plays Motion 34, holds 200 characters and no more, and Edit works until the card goes out and not after.
5. The day before, only friends who haven't signed get the last call push and see `V2BdayHomeLast`.
6. At midnight in the birthday person's zone the card goes out with every note so far; a late note on the day joins it with no second push; with no notes there is no card and no card push until the first note.
7. At 9 AM in the birthday person's zone they get the card push even with the group muted and Birthdays off; on a phone below the gate it says "Update Rounds to open it."; the crew chat gets the line for everyone.
8. On their first landing on Home that day, by a plain start, a return to the app or the push, the envelope comes up before the tour and What's new, as `V2BdayEnvelope`; in two groups, two envelopes one after the other. Later leaves `V2BdayHomeDay` for the rest of the day.
9. Motion 49 plays as its board, from the start on the envelope and from the window when opened from Home's card or the profile; Reduce Motion gets the fast crossfade; text never changes size in it.
10. The card matches `V2BdayCardOpen` and `V2BdayCardThanks`, every note in it but blocked authors'; Say thanks opens that group's crew chat with the box filled and sends nothing by itself.
11. Friends' Home and push on the day match `V2BdayHomeToday` and `V2BdayPushMore`, and the opened time appears once the card is opened.
12. The birthday person's profile lists their cards as `V2BdayYouCards`' Birthday cards section, seen by nobody else; the plan opens from their profile for 7 days after as `V2BdayPlanAfter`, then not.
13. Joining in the two weeks shows the plan with no push; the birthday person leaving drops it; a friend leaving keeps their note; a changed birthday moves it; Feb 29 works in a year without one.
14. A phone at or above the gate no longer gets the week-ahead `birthday` push; one below it still does and gets none of the new pushes.
15. A screen reader hears the notes, the envelope dialog and the gift mark as Builds 23 says. At the largest text size on a small phone nothing is cut off on any of the boards above.
16. The new boards are in `docs/built-boards.json` with their goldens; no existing golden changes except the Crew tab's, a member profile's, Home's and your profile's with a plan or card in them, each listed under "Look changes"; `flutter analyze`, `scripts/check_all.py`, the database tests and GitHub CI pass.

## Decided

Defaults so the plan is complete. Caleb's yes to the plan says yes to these; any can be changed. The deep dive's approved defaults are in Builds and aren't repeated here.

1. **Naming:** the feature is Birthday autopilot, this piece `bday-1`, its plan `docs/sprints/bday-1-plan.md`, its branches `bday-1/<topic>`, its pull requests "Birthday 1 · …". No sprint tag. Code lives in `lib/features/birthday/`.
2. **Motion 27's board stays in `design/motion/V2BdayCardMotion.dc.html`**, marked "Replaced by Motion 49 (Caleb, Dec 16). Not built." in `design/INDEX.md`, rather than deleted, so nothing is removed without a separate ask.
3. **Who is "everyone":** active members of the group, the birthday person left out. "5 of 7 have signed" counts everyone in the group but the birthday person, at that moment.
4. **The zone:** the birthday person's zone is read when the plan opens and kept for the plan, so midnight and 9 AM don't move if they travel. Each friend's 9 AM is their own latest phone's zone, read at the time, as today.
5. **New `app_config` keys:** `birthday_plan_days` 14, `birthday_plan_after_days` 7, `birthday_note_max_length` 200, `birthday_plan_min_app_version` set to the release `bday-1` ships in (release prep confirms it, as `crew_pushes_min_app_version` was). The phone reads the note limit from `app_config` as it does the others.
6. **Two pushes about one birthday at most before the day** for a signer (the heads-up), three for a non-signer (heads-up, last call). The week-ahead push is retired for phones that can open the plan (Builds 21). Say if you'd rather keep it as well.
7. **Bell rows:** the heads-up and last call each leave a bell row that opens the plan; the friends' push on the day leaves one that opens the crew chat; the card push leaves none (the envelope and Home's card are where it lives).
8. **The tile's line after signing** goes back to the countdown ("in 13 days"), keeping the gift mark, so the strip shows who still needs you.
9. **Words while the wishlist and chip-in aren't built:** the heads-up push and Home card say only what exists: "There's a card to sign. Priya can't see any of it." and "Sign the card for Priya. Priya can't see any of it." `bday-2` puts the board's words back ("…and a wishlist to look at", "Sign the card, look at the wishlist or chip in on a gift.") as each piece ships. If Caleb would rather the three ship together in one release, the board's words go in from the start.
10. **Say thanks' words** are the board's: "Thank you, everyone! I loved the card." The birthday person can change them before sending.
11. **"1 of 2" on a second envelope** sits where the date is, in the same style; the date moves into the line under the greeting. This isn't drawn; the join checks it against the board's spacing.
12. **A note can't be removed once signed, only edited.** There is no Remove button on the board. A deleted account's note goes with the account.
13. **The opened time** friends see is in their own zone ("9:14 AM"), from `opened_at`; the birthday person's later re-opens don't change it.
14. **The envelope remembers it was shown** per person, per plan, on the phone (preferences), from the moment it rises, so Later or a crash doesn't bring it back that day. A second phone shows it once too.
15. **No haptic** beyond Motion 34's and Motion 49's own, which their boards don't call for.
16. **Tour:** no new tour stop. Birthdays were out of the nine stops already.
17. **Goldens:** each part makes the goldens for the boards it owns with fakes; the join makes the full-screen board goldens and the changed screens' goldens with everything in.
18. **Testing,** as Caleb set on Dec 13: full suites on GitHub; each thread runs the tests for what it changed, `flutter analyze` and `scripts/check_all.py` locally; Part A runs the database tests in the container (project memory has the recipe); goldens are made locally with CI's Flutter.
19. **Two pull requests for Caleb:** "Birthday 1 · The server" (G and A: the migration, its tests, send-push, the Supabase repository), which opens into `dev` as soon as it's ready so `bday-2` and `bday-3` can start; and "Birthday 1 · The card" (the join of G, B, C, D and E). The server's PR changes nothing anyone sees, since no screen reads it until the second merges: the week-ahead push only stops for phones at the gate version, which isn't released yet.

## Parts

| Part | What it builds | Branch | Starts after | Done when lines |
| --- | --- | --- | --- | --- |
| G | Groundwork: commits the plan, the "Design:" commit, tokens and theme, `docs/SOURCES.md`, the agreed names, the models, the repository interface and its fake, the tilted note, the Home and plan slots, the stubs | `bday-1/groundwork` | this plan approved and PR 118 merged into `dev` | 16 (shape only) |
| A | The server: migration, access rules, scheduled job, pushes, crew chat line, the version gate, the Supabase repository, the seeds | `bday-1/server` | G pushed | 1, 2, 5 to 7 (server side), 13, 14 |
| B | Before the day, for friends: Crew tile, profile button, Home's three friend cards, the plan page and after | `bday-1/plan` | G pushed | 3, 5 (Home), 11, 12 (plan after) |
| C | Signing: sign, signed, edit, Motion 34 | `bday-1/sign` | G pushed | 4 |
| D | The card: the envelope, Motion 49, the opened card and its end, Say thanks, the card push's tap | `bday-1/card` | G pushed | 9, 10 |
| E | Where it waits: Home on your birthday, the envelope's show and its landings, your Birthday cards, the crew chat line | `bday-1/day` | G pushed | 8, 12 (cards) |
| Join | Merges G, B, C, D and E (and A if not yet in `dev`), makes the goldens, runs the checks, opens "Birthday 1 · The card" | `bday-1/card-join` | G, B, C, D and E pushed | 15, 16, and 3 to 12 on the joined app |
| Close | Checks on everything together, `/rls-audit`, review, phone steps, the note and the hand-off | `bday-1/close` | both pull requests merged into `dev` | all, on `dev` |

A, B, C, D and E run at the same time. G is a few hours. A opens its own pull request as soon as it is done.

### Part G · Groundwork

- **Builds:** the shape the other parts build on. Only one thing on screen: the tilted note.
- **Does, in order:**
  1. Commits this plan unchanged as `docs/sprints/bday-1-plan.md`.
  2. **"Design:" commit.** Copies the twelve new boards and their dark twins from the canvas at version `1797467484-3a8d` (or the live version, if Caleb has only moved notes since) into `design/screens/light/` and `dark/`, and `MotionCardArrives` into `design/motion/`. Adds `tilt-sm`, `tilt-md`, `tilt-lg`, `confetti-turn` and the `display` style to `design/tokens.json` (Appendix A) and `design/system/rounds-tokens.css`. Adds a "Birthday piece 1 · The card" section to `design/INDEX.md` and `design/index.json` (Motion 49), moving the five Dec 6 boards this piece builds under it, and marks Motion 27 as Decided 2 says. Commit message "Design: birthday card boards, Motion 49 and the tilt, confetti and display tokens (Caleb, Dec 16)", saying Caleb approved the boards and Motion 49 on Dec 16 and approving this plan said yes to the commit. The pre-edit hook blocks `design/`; Caleb's local setting allows it, and this commit is his ask.
  3. Runs `dart run tool/generate_theme.dart`, teaching the generator the angle tokens (`AppAngles`, in turns or radians, named once) and the `display` style if it doesn't read them yet.
  4. Adds the row `| Rounds · Birthdays | https://claude.ai/artifact/9Sd4DzpPUN3GwMS2qmAPG3 |` to the canvas table in `docs/SOURCES.md`.
  5. Adds the two tables, the four server functions and the four push kinds to `docs/names.json`.
  6. **The agreed names, as stubs with their comments,** in `lib/features/birthday/`:
     - `birthday_models.dart`: `BirthdayPlan` (id, group, person, birthday date, opens, sends, closes, sent, opened, signed count, group size, whether you signed, your note), `BirthdayNote` (author id, name, colour, words, written), `BirthdayCard` (plan id, group id and name, mark, date, notes, opened), `HomeBirthday` (a sealed class: `HeadsUp`, `LastCall`, `FriendToday`, `YourCard`).
     - `birthday_repository.dart`: `BirthdayRepository` (`openPlans(groupId)`, `plan(planId)`, `notes(planId)`, `sign(planId, words)`, `homeBirthdays(groupId)`, `myCards()`, `cardsToday()`, `markOpened(planId)`), and `fake_birthday_repository.dart` with Priya's case from the boards, for every part's tests.
     - `birthday_providers.dart`: the providers, with the fake until A's Supabase one is wired.
     - `notes/birthday_note_tile.dart`: the tinted, tilted note, built from `V2BdayCard`'s note (the one shared widget both C and D draw), with its test and golden.
     - `home/home_birthday_slot.dart`: one widget placed in Home above Coming up by G's one line in `home_scroll_body.dart`, that draws `homeBirthdays` as stubs `HomeHeadsUpCard`, `HomeLastCallCard`, `HomeFriendTodayCard` (B's) and `HomeYourCardCard` (E's), each in its own file.
     - `plan/plan_rows.dart`: the plan page's list of rows, so `bday-2` and `bday-3` add a row each with one line.
     - `card/birthday_card_opener.dart`: `BirthdayCardOpener.open(context, planId, {fromWindow})`, which D fills.
     - Routes in `lib/core/navigation/app_routes.dart`: `birthdayPlan`, `birthdaySign`.
     - Push kinds in `lib/core/pushes/push_kind.dart`, with their targets left for B (plan) and D (card).
     - `lib/core/theme/birthday_amounts.dart`: amounts the boards use that have no token (the envelope's size, the confetti count), each named once with its board.
  7. The shared strings for the frame: "Priya's birthday", "Open the birthday plan", "Sign the card", "Priya can't see the plan.", "Signed so far · {count} of {total}", the note's screen reader line, so parts never add the same key.
  8. Pushes the branch. No pull request: it goes in with A's.
- **Owns:** `docs/sprints/bday-1-plan.md`, `design/`, `tool/` (the generator), `lib/core/theme/generated/`, `docs/SOURCES.md`, `docs/names.json` at its first commit, and the files in step 6 at their first commit. After G, each stub belongs to the part named.
- **Gives the other parts:** the names above, as a part note `docs/sprints/bday-1-part-g.md`.

### Part A · The server

- **Builds:** lines 1 to 4, 10 to 12, 17 (the line), 18 (the push), 21, 24, and the server side of 14 (blocked authors left off).
- **Owns:** one migration in `supabase/migrations/` (dated after the newest in `dev`), its tests in `supabase/tests/` (access as each test person, the job's timing in several zones, Feb 29, joins, leaves, deletes, the version gate), `supabase/functions/send-push/` (the four kinds' words in `push_words.json`, `birthday_card` on the always list, the gate for older phones and their "Update Rounds" words), `lib/features/birthday/data/supabase_birthday_repository.dart` and its wiring in `birthday_providers.dart`, the seeds (`supabase/seed.sql`, `scripts/seed_cases.sh`), the spec rows for the two tables ("Caleb's edit"), and `docs/names.json` after G.
- **Leaves alone:** every screen.
- **Gives the other parts:** the real repository behind G's interface.
- **Done when:** lines 1, 2, 13 and 14, and the server side of 5 to 7; `/rls-audit` on its branch.
- **Notes:**
  - The plan's rows are read by friends through row-level security; the birthday person reads only `birthday_cards()`, a definer function that returns their sent cards with notes, less authors they've blocked (`blocks`). Notes are written only through `sign_birthday_card`, which checks the limit and that the card hasn't gone out (or is a first late note on the day).
  - `queue_birthday_plans` takes `at` like `queue_birthday_pushes`, so tests run any moment; two runs take turns on one advisory lock. Write the crew chat line as a `group_messages` system line `birthday_today` with the person's id and name, like the made lines.
  - `queue_birthday_pushes` sends the week-ahead push only to people whose latest phone is below `birthday_plan_min_app_version` (Builds 21), reading `device_tokens.app_version` as the crew chat's gate does.
  - New error codes from the next free one (RD086 on `dev` today; check on the day).
  - Opens "Birthday 1 · The server" into `dev` with G's commits, as soon as its checks pass.

### Part B · Before the day, for friends

- **Builds:** lines 5 to 8, 18 (Home and the push's target) and 20.
- **Screens and boards:** `V2BdayCrew`, `V2BdayMember`, `V2BdayHome`, `V2BdayHomeLast`, `V2BdayHomeToday`, `V2BdayPlan` and `V2BdayPlanAfter` (Group card rows), light and dark.
- **Owns:** `lib/features/birthday/plan/` (the page, before and after, the Group card row), `lib/features/birthday/home/home_heads_up_card.dart`, `home_last_call_card.dart`, `home_friend_today_card.dart`; the tile's change in `lib/features/crew/crew_birthday_card.dart` and `crew_birthdays.dart`; the button in `lib/features/member/member_page.dart`; Coming up's birthday row leaving out a planned birthday (`lib/features/home/coming_up_section.dart` or where the row is chosen); the targets of `birthday_heads_up`, `birthday_last_call` and `birthday_today` in `lib/core/pushes/push_target.dart`.
- **Leaves alone:** signing (C's), the card (D's), the birthday person's Home card (E's).
- **Done when:** lines 3, 5 (Home) and 11, and 12 (the plan after), on the fake.
- **Notes:** the Group card row opens `AppRoutes.birthdaySign`, which C fills. Say happy birthday opens the crew chat as the crew chat card does.

### Part C · Signing

- **Builds:** line 9.
- **Screens and boards:** `V2BdayCard`, `V2BdayCardSigned`, light and dark, and Motion 34.
- **Owns:** `lib/features/birthday/sign/` and the route `AppRoutes.birthdaySign`.
- **Leaves alone:** the note tile (G's; a change to it goes in C's part note and to the join).
- **Done when:** line 4, on the fake.
- **Notes:** the field counts to `birthday_note_max_length` from `app_config`, as the chat box does. "Still to sign" names everyone left, in name order, joined as the app joins names elsewhere.

### Part D · The card

- **Builds:** lines 12 (the tap), 13 (the envelope itself), 14, 15 and 23's envelope.
- **Screens and boards:** `V2BdayEnvelope`, `V2BdayCardOpen`, `V2BdayCardThanks`, light and dark, and Motion 49.
- **Owns:** `lib/features/birthday/card/` (the envelope in the Window, the plum card, its end, Say thanks, `BirthdayCardOpener`), the target of `birthday_card` in `push_target.dart` (Home, then the envelope).
- **Leaves alone:** when the envelope comes up (E's); the Window component itself (a need goes in the part note).
- **Done when:** lines 9 and 10, on the fake.
- **Notes:** reuse the Window's backdrop and rise (`lib/core/widgets/window/`) for the envelope, and What's new's opener for the shape of `open`. Confetti and the tilts read the new tokens; every amount without a token goes in `birthday_amounts.dart`. Say thanks pushes the crew chat with a prefilled draft; check how the crew chat box takes one, and add the smallest hook if it can't.

### Part E · Where it waits

- **Builds:** lines 13 (when it comes up), 16, 17 (drawing the line) and 19.
- **Screens and boards:** `V2BdayHomeDay`, `V2BdayYouCards` (Birthday cards section), `V2BdayCrewChatDay`, light and dark.
- **Owns:** `lib/features/birthday/home/home_your_card_card.dart`; `lib/features/birthday/day/` (the envelope's `AfterHomeShow` at `order` 0, its line in `lib/core/after_home/after_home_providers.dart`, the watch for a return to the app that lands on Home, the per-plan memory of Decided 14); the Birthday cards section in `lib/features/you/` (`you_page.dart` and a new file); the `birthday_today` line in `lib/features/chat/chat_line.dart`.
- **Leaves alone:** the envelope and the card (D's: it calls `BirthdayCardOpener`); the gate's own files.
- **Done when:** line 8, and 12 (the cards section), on the fake, with a test that the envelope takes an open ahead of a due What's new.
- **Notes:** the return-to-app watch shows the envelope only when Home is on top and nothing is over it, and never twice for a plan. In two groups it opens D's opener once per card, in turn.

### Join · The card

- One thread, once G, B, C, D and E are pushed: merges them onto `bday-1/card-join` (cut from `dev`, with A's pull request merged or merged in), keeping both sides of the strings file.
- Adds `test/board_shots/bday_1_shots.dart` with the seventeen boards' screens and their dark twins, makes their goldens with CI's Flutter, and adds them to `docs/built-boards.json` (not shipped); regenerates the changed Crew, member, Home and You goldens and lists them under "Look changes".
- Runs `/design-check` on the Crew tab, Home's cards, signing, the envelope and the card, `flutter analyze`, the changed tests and `scripts/check_all.py`.
- Opens "Birthday 1 · The card" into `dev` with the part notes and what to check on the phone (a simulator with the clock moved works for every date).

### Close

Starts once both pull requests are merged into `dev`. One thread, `/sprint bday-1 close`:

- the full checks on `dev`;
- `/rls-audit` (the two tables, as each test person, before, on and after the day), and a `reviewer` pass over the piece against this plan;
- the phone steps, `docs/sprints/bday-1-phone-steps.md`: two real phones in different groups' roles, a seeded plan, signing and editing, the day before, the day (push, envelope, Later, Home's card, the card, Say thanks), friends' Home, the profile's cards, an older build for the "Update Rounds" push, Reduce Motion, VoiceOver and TalkBack, the largest text size;
- `/handoff`: the note `docs/sprints/bday-1.md` and `docs/HANDOFF.md`, which says release prep sets `birthday_plan_min_app_version`.

## Appendix A · The tokens (go into `design/tokens.json`)

From the canvas's compiled tokens (`rounds-tokens.css`, the design system's Dec 6 additions), which the Dec 6 boards already use as `--tilt-sm`, `--tilt-md`, `--tilt-lg`, `--confetti-turn` and `.display`:

| Token | Value | Usage |
| --- | --- | --- |
| `tilt-sm` | 1deg | A note on the birthday card, turned slightly; the next note turns the other way. |
| `tilt-md` | 1.5deg | A note on the birthday card, a little more. |
| `tilt-lg` | 2deg | A note on the birthday card, the most a note ever turns. |
| `confetti-turn` | 45deg | The turn a piece of confetti starts from as it falls. |
| `display` (type, Wordmark's family) | 56px / 56px, 800, -0.03em, optical size 56 | The greeting on the birthday card and the envelope: "Happy birthday, Priya". Never longer than three short lines. |
