### Steps on real phones · Money piece 1

Money piece 1 ("Money in the event") adds a host's cost per person, paying your share from the event, the split offer on the host's Home and Split the cost. The tests prove the logic. These steps cover what only phones show: Venmo and Cash App opening, the push, a second phone, a phone still on 1.5, and the motions.

The migration is `20261215010000_money_in_the_event.sql`. It reached staging (`staging-dev`) with the merge into `dev`. Steps 1 to 4 and 6 run on the local stack or staging. Steps 3.4 (two phones), 5 (a 1.5 phone) and the pushes run on staging.

Claude walked steps 1, 2, 3 (but 3.4), 4 and 6 on the iPhone 17 Pro simulator on Dec 14, against the local stack, with Caleb watching; each passed with no errors in the log. Not run there: Venmo and Cash App actually opening (not on a simulator), the `expense_new` push, a second phone, a 1.5 phone, and the smallest phone.

**Before you start**

1. Two phones in The Usuals. On one sign in as Sam, on the other as Jordan ("Sign in as" list in a debug build, or the real accounts on staging). Sam has Venmo, Cash App and Zelle handles saved (You, Pay links).
2. Check light and dark on at least one step: Settings, Appearance, Dark, then back to Automatic.

**1. Cost per person (Done when 1).**
1. As Sam, New event: tap Cost per person, type 15, Done. The row reads "About $15". Send.
2. The event page reads "Hosted by Sam · about $15 each" for Sam ("You're hosting · about $15 each"), and the Costs card "About $15 each · your estimate".
3. As Jordan, before answering, open it: "Hosted by Sam · about $15 each" and "About $15 each · Sam's estimate".
4. As Sam, Edit event: change it to $20 and save. Jordan's page reads $20. Edit again and Remove: both lines go on both phones.

**2. Paying your share from the event (Done when 5, 6).**
1. As Sam, add a cost of $30 to the event, split with Jordan. Sam's Costs row reads "… $30 · 1 hasn't paid".
2. As Jordan the row reads "… $30 · you owe Sam $15". Tap it: the pay sheet reads "You owe Sam $15.00".
3. Tap Pay with Venmo: Venmo opens with $15.00 filled in. Back, then Pay with Cash App: the same. Copy Sam's Zelle copies the handle.
4. Mark as paid: the check plays and the row reads "Paid". Undo: it owes again, and the Money tab's balance with Sam comes back. Mark as paid again: on Sam's phone the row reads "everyone's paid".

**3. The split offer (Done when 2, 3, 4).**
1. As Sam, host an event for today with Jordan and Alex Going and Morgan Maybe. The morning after (on staging, once its day has ended), Sam's Home shows "Split the cost?" with "3 people came", above Coming up. Jordan's and Alex's Homes show nothing.
2. Tap Split it: "Who came · 3" lists You, Jordan and Alex, not Morgan. Type "Pizza" and $30.01: $10.01 for you, $10.00 each for the others. Tap Alex: the amounts fade to $15.01 and $15.00. Tap Split $30.01 among 2. Back on Home the card folds away and Coming up glides up. Jordan gets the push, and the cost is on the event and in the Money tab.
3. On another ended event, tap Not this time: the card slides off to the left, then its space closes. It doesn't come back after closing the app.
4. On Sam's second phone (or after signing in again), that card isn't there either.
5. On a third, have Jordan add a cost to the event first. Bring Sam's app back to the front: the card folds away on its own.
6. An event where nobody else was Going offers nothing.
7. Turn on Reduce Motion (Settings, Accessibility, Motion) and tap Not this time on one more: the card fades away, nothing slides.

**4. A past event's cost (Caleb, Dec 14).**
1. As Jordan with a share still unpaid on an event that has ended, open it. Its cost card reads "Sam paid $36 · you owe $18". Tap it: the pay sheet opens.
2. The Money tab still lists what Jordan owes Sam from it, however old the event is.

**5. A phone still on 1.5 (Done when 8).**
1. On a phone with 1.5 against staging, open an event with an estimate and costs: it opens as before, with no estimate line.
2. Make an event and edit it on that phone: both save. If Sam set an estimate on a newer phone, the 1.5 edit keeps it.

**6. Fit (Done when 9).**
1. On the smallest phone, at the largest text size, open the cost per person sheet, the pay sheet, the offer card and Split the cost: everything grows and scrolls, and Done, Remove, Mark as paid and Split stay reachable.
