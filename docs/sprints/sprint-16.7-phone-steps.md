### Steps on real phones

Sprint 16.7 is a clean-up. Four of its items show on a phone:
- the circle name field's limit;
- Do it again on a circle's event;
- the host's Secret Santa card at the largest text;
- profile and group photos after a long time away.

Every step is for the iPhone against the local stack. The migration changes nothing a person sees.

The tests already prove what a fake phone can, with no phone:
- **The circle name** stops at 40 (`test/features/circles/circle_form_test.dart`).
- **Do it again** opens on the circle, or on the group for a group event (`test/features/circles/circle_do_it_again_test.dart`).
- **The Crew skeleton** holds the circles it last showed (`test/features/circles/crew_circles_skeleton_test.dart`).
- **The Secret Santa chip** fits at the largest text on the smallest phone, at Roboto's widths (`test/features/event/santa_question_test.dart`). `AppChip.widthOf` matches the drawn chip at three text sizes and with Bold Text (`test/core/widgets/chip_test.dart`).
- **Photo links** are made again after 3 hours away, and not sooner (`test/core/photos/photo_link_renewal_test.dart`).

The steps below prove what only a phone can.

**Before you start**

1. Run `supabase db reset --local`, then `scripts/seed_cases.sh --check`. Expect it to pass. Then run `scripts/seed_cases.sh`.
2. Run the app on the iPhone against the local stack, with the phone and the Mac on the same Wi-Fi.

**1. The circle name stops at 40.**
1. As Sam, open Crew and tap New circle.
2. Type or paste a name longer than 40 characters. Expect the field to stop at 40 and count down as it nears the end, as the group name field does.

**2. Do it again stays with the circle.**
1. The cases give Sam's circle Climbers one event coming up, "Climbing gym", and no past one. As Sam, open Climbers and make an event with New event for Climbers, dated today. Come back to this step tomorrow, once it is past. Or come back the day after Climbing gym.
2. Open the past event and tap Do it again. Expect New event with the event's name filled in, Who's it for on the circle, and the button reading "Send to" the circle.
3. Do the same on a past group event. Expect Who's it for on the group.

**3. The host's Secret Santa card at the largest text.**
1. In Settings › Accessibility › Display & Text Size › Larger Text, turn on Larger Accessibility Sizes and drag to the largest.
2. As Sam, the host of Holiday swap, answer Not this year to its Secret Santa.
3. Open Holiday swap. Expect "Secret Santa" and the chevron on one line, and the whole "Not this year" chip on its own line under them, with no stripes and nothing cut off.
4. Set the text size back.

**4. Photos after a long time away.**
1. As Sam, make sure Sam and the group have photos (Your profile and Manage group).
2. Put the app away for more than 3 hours. Leaving the phone overnight is fine.
3. Bring it back. Expect every face and the group's mark to show their photos, not initials, perhaps after a moment's load.

**5. The Crew tab keeps its circles' room.**
1. As Sam, open Crew, then switch to another group and back.
2. Expect the loading shape to hold the circle tiles Sam's group had, so Members doesn't jump down when it lands. Only the first open after a launch holds none. On a quick network the loading shape may not show at all, which is fine.
