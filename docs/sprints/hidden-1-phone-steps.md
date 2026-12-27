### Steps on a real phone · Hidden piece 1

Hidden piece 1 takes every word about Rounds+ out of a group that doesn't have it: no Photos page on a past event, no App icon row in Settings, no padlocks. A group whose Rounds+ ended keeps its photos under a plain line. The tests prove the rules; these steps show them on a phone. One iPhone is enough, and it takes about five minutes.

**Before you start**

1. A build of `dev` with this piece in it, against staging, with staging's test switch on (`docs/RELEASES.md`, "Staging, before the first test").
2. Someone in **one group only**, which has never had Rounds+ and has a past event. The App icon row goes by all of a person's groups, so another group with Rounds+ would keep it there.
3. Don't use `'off'` to take Rounds+ away from a group with old crew messages: they are cleared that night, as in any free group. The steps below use `'lapsed'`.

**1. A free group (Done when 1).**
1. Open the past event. It is one page: no Details and Photos switch. Swipe across it: nothing turns.
2. Look round Home, Crew, Group settings and the crew chat. Nothing says Rounds+, and nothing has a padlock.

**2. The App icon row (Done when 2).**
1. Your profile, Settings: under Appearance there is no App icon row.
2. Stay on Settings and run `select public.set_test_plus('<group id>', 'active');`. The row appears by itself within a few seconds.
3. Tap it, pick Party and leave the picker open. Run `select public.set_test_plus('<group id>', 'lapsed');`. The picker goes back to Settings by itself, and the row goes.
4. Put Rounds away and open it again: the iPhone says the icon changed, and it is Standard.

**3. After Rounds+ has ended (Done when 3).**
1. Set the group `'active'`, add two photos to the past event, then set it `'lapsed'`.
2. Open the event's Photos: a yellow line reads "Rounds+ ended on" and the date, with no button. Open a photo and save it. There is no Add.
3. Group settings still has the Album row, and the album has the same yellow line, with no button.
4. Open a past event with no photos: one page, no switch.
