### Steps on real phones

Sprint 10 adds one migration, `20261202053619_create_money.sql`. Steps 1 to 3 need two real phones, Sam's and a second, as each friend. Step 1 needs Venmo and Cash App installed on the phone that pays; step 2 needs the pushes working. The rest of the Done when list is proved by tests (the table at the end says which).

**Before you start**

1. The migration is on live only after Caleb's `supabase db push --remote` (after a `--dry-run`). To check it in the dashboard's SQL editor: `select count(*) from public.expenses;` answers a number, not an error, and `select count(*) from public.expense_shares;` too. (Or the simulator build with `.env.json` for a local-stack try, which needs `supabase db reset` first and then the Sprint 8 steps to make The Usuals.)
2. Install the build of the `sprint-10/money` branch on both phones, pointed at live, in **profile** mode: `flutter run --profile --dart-define-from-file=.env.live.json` with the phone plugged in. A release build hides "Sign in as" (it is behind `kReleaseMode`).
3. The test people are Sam, Jordan, Alex, Riley, Casey, Morgan and Taylor; Sam owns The Usuals with Jordan and Taylor in it. Sign phone 1 in as Sam and phone 2 as Jordan. Sam makes an event, "Pizza night", for tomorrow evening, and Jordan and Taylor have answered Going.
4. Steps marked **waiting on Firebase** need the Firebase project, the Apple key, `send-push` redeployed (it learned the three money pushes this sprint) and the `send-push` secrets (Sprint 6's Part B). They can't pass until then.
5. For step 1 the paying phone needs the Venmo app and the Cash App app signed in to any account. Don't send any money: stop on each app's own pay screen.

**1. Pay opens Venmo and Cash App with the person and the amount filled in, and Zelle copies.**
1. Pay links are set from the first-cost sheet in Add expense (changing them from your profile is Sprint 11). As Sam on phone 1, tap Add expense, enter $36, "Pizza", pick Pizza night, leave Jordan and Taylor in. Expect Send to turn on only once the amount, the note and the event are all filled. Tap Send. Expect a sheet asking for pay links, since Sam has none: fill Venmo `sam-test`, Cash App `samtest`, Zelle `sam@example.com` (use a real Venmo and Cash App handle if you want the apps to find the person) and Save. Expect the cost to be added after it. (Skipping the sheet must also add the cost: try that once with another person.)
2. Expect the Expense screen, Sam as the payer, Jordan and Taylor each owing $12, the split "3 ways".
3. Phone 2 is Jordan, who now owes Sam $12.
4. On phone 2 (Jordan), open the Money tab. Expect "You owe Sam $12" with Pay. Tap Pay. Expect Settle up: "You owe Sam", the amount $12, "Pizza night", and three rows, Venmo, Cash App and Zelle, with Open on the first two and Copy on Zelle.
5. Tap Open on Venmo. Expect the Venmo app itself to open on a pay screen for `sam-test` with $12 and the note "Pizza" already filled in. Don't send. Come back to Rounds (swipe up or the back gesture). Expect Settle up as you left it.
6. Tap Open on Cash App. Expect the Cash App app to open with `$samtest` and $12 filled in. Don't send. Come back.
7. Tap Copy on Zelle. Expect a toast "Copied. Send Sam $12 from your bank app." Open Notes and paste. Expect `sam@example.com`.
8. Repeat step 5 on a phone **without** Venmo installed. Expect Venmo's page to open in the browser (it is a web link) and not an error. If nothing opens at all, expect "Couldn't open Venmo. Try again." and Retry.

**2. Either side marks it paid, the other gets the push, and Undo puts it back. (Pushes: waiting on Firebase.)**
1. Phone 2 (Jordan) is on Settle up from step 1, owing Sam $12. Tap Mark as paid. Expect the Paid state, "You and Sam are all square", "$12 for Pizza night, marked paid just now. Sam has been told." and Undo and Done. Expect the circles meeting and a tick, no jump in the text size.
2. On phone 1 (Sam), with the app in the background and the screen locked, expect a push from Rounds naming Jordan and the $12 within a few seconds. Count it. Then open the app, and expect the bell's dot and a row "Jordan paid you $12" (or its wording) in the bell. Tap the row. Expect the Money tab, with Jordan gone from "Owed to you".
3. On phone 2, tap Undo. Expect Settle up back as it was, "You owe Sam", with $12. On phone 1, pull the bell down. Expect the "Jordan paid you" row gone, with no new push. Expect Jordan back in "Owed to you" on the Money tab.
4. The other side: on phone 1 (Sam), open "Owed to you" for Jordan and tap Mark as paid. Expect "Jordan has been told" and, on phone 2, a push and a bell row. Tap Undo on phone 1. Expect Jordan to owe $12 again, and the bell row gone on phone 2.
5. Mark it paid again as Jordan and leave it. On phone 1, try to delete the cost from its Expense screen. Expect no Delete or Edit, because someone has paid.
6. A new cost: as Sam, add "Drinks", $20, with Jordan and Taylor in. Expect a push on both other phones (or Taylor's second sign-in) saying Sam added a cost, with the event and their share, and none on Sam's own phone. Turn pushes for Rounds off on a phone and repeat. Expect no push there, and the bell row still arriving.

**3. A second nudge on the same day is refused. (Push: waiting on Firebase.)**
1. As Sam on phone 1, open Money, "Owed to you", Taylor. Tap Nudge Taylor. Expect "Nudge sent to Taylor", the button turning to "Nudged today" and off.
2. Taylor's phone (or Jordan's, signed in as Taylor) gets a push, "Sam is waiting on $12" or its wording, once. Tapping it opens Taylor's Money tab.
3. Close and open the app on phone 1, and look at Taylor again. Expect still "Nudged today", and no way to tap Nudge.
4. Tomorrow (or after 24 hours, which the server counts, not the calendar day), expect Nudge back, and one more push when you tap it.

**4. Paying the last thing you owe ends on All square. (Motion 6)**
1. Phone 2 as Jordan owes Sam only $12 (from step 1). Open Settle up and Mark as paid. Expect Done to take Jordan back to the Money tab on "All square" with "Nobody owes anybody." in the place of the two totals, and the cost still in Activity as "Paid".
2. Make Jordan owe two people first (Sam and Taylor each add a cost with Jordan in), mark Sam's paid, and expect Jordan **not** to be square, the totals showing only what is owed to Taylor.

**5. Offline, Pay and Nudge can't be tapped.**
1. On phone 2 as Jordan, owing Sam, turn on airplane mode. Open Money. Expect the "You're offline" banner and Pay (and Mark as paid) greyed out, and not responding when tapped. Tap one. Expect nothing: no spinner, no toast.
2. Open Settle up. Expect "Pay when you're back" and Open, Copy and Mark as paid off.
3. On phone 1 as Sam, offline, open Owed to you. Expect "Nudge when you're back" and Nudge and Mark as paid off.
4. Turn airplane mode off. Expect the banner to go and the buttons to turn on, with no pull down.

**6. Nobody outside the group reads a cost or a share.**
1. Sign phone 2 in as Riley, who is in no group with Sam. Expect Money to say "No costs yet" and nothing about Pizza night, and no Costs card on any event of The Usuals (she can't see the events either).
2. Nothing here needs more than the tests: `supabase/tests/money_access_test.sql` covers the signed-out caller and the non-member for both tables, and `test/local_stack/money_local_stack_test.dart` as Alex.

**What the tests prove, so you don't have to try it on a phone**

| Done when | Proved by |
| --- | --- |
| $10 three ways adds up to exactly $10, extra cent on the payer | `supabase/tests/money_expenses_test.sql`, `test/features/expense_form/expense_form_logic_test.dart`, `test/local_stack/money_local_stack_test.dart` (line 1) |
| Pay opens Venmo and Cash App, Zelle copies | The screen opens the right links and copies: `test/features/settle/settle_screen_test.dart`. The apps opening: step 1, on a real phone |
| Either side marks paid, the other is told, Undo | `supabase/tests/money_settle_test.sql`, `test/features/settle/`, `test/local_stack/money_local_stack_test.dart` (line 2). The push arriving: step 2, on real phones |
| A second nudge the same day is refused | `supabase/tests/money_settle_test.sql`, `test/features/settle/owed_screen_test.dart`, `test/local_stack/money_local_stack_test.dart` (line 3). The push arriving: step 3 |
| The last payment ends on All square | `test/features/settle/settle_screen_test.dart`, `test/features/money_tab/money_screen_test.dart`, `test/local_stack/money_local_stack_test.dart` (line 4). Step 4 for how it looks and moves |
| Nobody outside the group reads a cost or share | `supabase/tests/money_access_test.sql`, `test/local_stack/money_local_stack_test.dart` (line 5) |
| Offline, Pay and Nudge can't be tapped | `test/features/settle/`, `test/features/money_tab/money_screen_test.dart`, `test/features/expense/expense_screen_test.dart`. Step 5 for the real thing |
