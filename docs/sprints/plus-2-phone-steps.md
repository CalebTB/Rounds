### Steps on real phones · Rounds+ piece 2

Rounds+ piece 2 is the app icons and the nudge voices. The tests prove the rules on the server and in the app, every screen has its goldens, light and dark, and the close ran the voices through the app's own code against a real local server. The icons were seen changing on Caleb's iPhone on Dec 25 ("this works!"), in an earlier build. No line below has been walked in full. These steps cover what only phones show: Apple's own message, the Home Screen, a real push, and Rounds+ ending while the app is away.

The steps come from the notes of Parts B and A2 (`plus-2-part-b.md`, `plus-2-part-a2.md`), changed for what `hidden-1` took out since (no padlocks, no See Rounds+). One iPhone does the icons and most of the voices; step 3.3 wants a second phone signed in as someone else. About fifteen minutes.

**Before you start**

1. A build of `dev` with this close merged, against staging. It has to be the iPhone app, not a test build without the icon files: if Settings never gets an App icon row in step 2, say so.
2. Staging's test switch is on, and its push secrets are set, or no push arrives (`docs/RELEASES.md`, "Staging, before the first test").
3. Phone 1 is the owner of a group, below Sam in The Usuals, and that group has no Rounds+. Sam is in **no other group with Rounds+**: one is enough to keep the App icon row. Test Group was given a test pass on staging until Jan 25; end it first if Sam is in it.
4. Phone 2 is another member, below Jordan, with notifications on, and an event coming up that Jordan hasn't answered.
5. **Turning Rounds+ on and off.** Run this whole block in staging's SQL editor, never on live. `'active'` starts Rounds+ and `'lapsed'` ends it. The first lines are needed: the last one alone answers "not signed in" there. Don't use `'off'`: a group that never had Rounds+ has its year-old crew messages cleared that night.

   ```sql
   begin;
   select set_config('request.jwt.claims',
     json_build_object('sub', owner_id, 'role', 'authenticated')::text, true)
   from public.groups where id = '<group id>';
   select public.set_test_plus('<group id>', 'active');
   commit;
   ```

**1. A group without Rounds+ sees neither.**
1. Sam's profile, Settings: under Appearance there is no App icon row.
2. The Usuals' Group settings: no Nudge voice row under Nudges, and no gap where it would be.

**2. App icons (iPhone).**
1. Stay on Settings and run `'active'`. The **App icon** row opens by itself within a few seconds, with the Rounds icon and "Standard".
2. Tap it. Standard has the check, the five others have empty rings, and the line under them names The Usuals.
3. Tap **Coral**. The check pops onto it, the iPhone shows its own message, and no "Couldn’t change your icon" shows. The Home Screen wears the coral icon.
4. Tap **Mono** straight after: a second change works too. Then try Party, Daylight and Midnight.
5. On the Home Screen, look at each in the phone's Dark, Tinted and Clear icon looks. Midnight is the faintest when tinted.
6. Back on Settings the row names the icon you left on.
7. With Coral on, have someone write in the chat. The notification should wear the coral icon, as should Rounds in Spotlight. If it shows the standard one, restart the phone and try once more: iPhones since iOS 18.1 can keep the old one a while, and the app can't change that.
8. Turn on Airplane Mode, close Rounds and open it again: the icon stays Coral.

**3. Nudge voices.**
1. Sam, The Usuals' Group settings: **Nudge voice** is under Nudges and says Standard. Open it.
2. Tap **Playful**. The check pops across, and the three samples change their words one after another without changing size. Go back: the row says Playful.
3. From the event Jordan hasn't answered, nudge Jordan. Jordan's push has the event's name over "Sam is saving you a spot. Are you in?", and Jordan's bell reads the event's name, a dot, and the same sentence.
4. On phone 2, open the same group's settings: no Nudge voice row.
5. On phone 1, open Nudge voice, turn on Airplane Mode and tap **Dry**. The check goes back to Playful and a toast says it couldn't change.
6. Leave the toast up, turn Airplane Mode off and tap **Standard**. The toast goes and Standard stays. (Until the close, the old toast's Retry could still put Dry back.) Then tap **Playful** again.

**4. Rounds+ ends.**
1. Open Nudge voice and run `'lapsed'`. The page goes back to Group settings by itself and the row folds away.
2. Nudge Jordan about another event: the push and the bell are in the usual words. The nudge from step 3.3 keeps its Playful words.
3. Run `'active'` again. The row comes back, still saying Playful.
4. Open App icon with Coral on, go to the Crew tab, and leave Rounds. Run `'lapsed'`. Open Rounds: the iPhone shows its message and the icon is Standard. (This went wrong until the close fixed it: with the picker left open, Coral stayed.) Home's Settings has no App icon row.

**5. Small phones, big text, Reduce Motion.**
1. With Rounds+ on and the text size at its largest, open App icon and Nudge voice: nothing is cut, and in the samples the picture goes over the words.
2. Turn on Reduce Motion: a pick only fades.
3. Turn on VoiceOver: each row says its name, and "on now" for the one that is.

**6. If you have them to hand.**
1. An Android phone in a group with Rounds+: Settings has no App icon row, and Nudge voice works as on the iPhone.
2. An iPhone older than iOS 26: step 2 again. Nothing older was ever tried.

**What to tell me afterwards**

- Anything that looked wrong, by step number, and which iPhone and iOS it was on.
- Whether the notification wore the picked icon (2.7).
- Which of the defaults in `docs/handoff/open-questions.md`, under Rounds+ piece 2, you want changed.
