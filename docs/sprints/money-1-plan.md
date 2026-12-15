# Money piece 1 · Money in the event · the plan

**Approved by Caleb on Dec 14, 2026** ("Approve both as written" on the thread's card, 8:39 AM Central), together with its Decided list.

Written on Dec 13, 2026 (evening, Central), in the thread "Plan money and nudges sprints", from Sprint 21's entry in `docs/plan/sprint-plan.md`, set 5 in `docs/plan/v2-screen-build-notes.md` (approved Dec 6), the boards on the Money canvas (https://claude.ai/artifact/Qf1u4T4fuGuuMqJsUMpqvW) and in `design/`, and the repo on `dev` at `9f5a1fe` (Chat piece 1 merged, Chat piece 2 open as PR 93). Changes Caleb asked for:

- Dec 13: Money in the event moves ahead of Sprints 18 to 20, because Chat pieces 4 and 5 need it, and Chat is finished all the way through before the website resumes.
- Dec 12: features ship in pieces with names instead of numbered sprints. Sprint 21 becomes the feature **Money**, and this is its first piece, `money-1`.

**Split from Sprint 21 (default, see Decided 1):** the guest's half (a web guest's share on the website, and a guest in a split) is its own piece, `money-2`, planned in `money-2-plan.md`. It waits for the website (Sprint 18), whose open PR 90 rewrites the same guest server code and whose Part C owns the guest page.

## The piece

**Goal:** money lives in the event. The host can put a cost per person on the form, everyone sees it before answering, after the event the host is offered a split among the people who came, and your share and the pay links are one tap away on the event page. Rounds still never moves the money.

**Needs first:**

1. **Chat piece 2 (PR 93) merged into `dev`.** It changes the New event form (`lib/features/event_form/`), the event page's chat card, `send-push` and the notification kinds, and adds migrations up to `20261213230058`. Building on top of it unmerged would mean redoing the form. Nothing else open is needed: PR 90 (Sprint 18, held) is not.
2. The boards are already in `design/` (light and dark, approved Dec 6) and listed in `design/INDEX.md` under "Sprint 21 · Money in the event". No Design commit is needed. The first part checks that the Money canvas copies match `design/`; if one differs, it stops and says which.

**Screens** (Money canvas, Planned page; each light board has a `DarkV2…` twin):

- New event, cost per person: `V2CostCreate`
- Event page, the cost before you answer: `V2CostEvent`
- Home, the host is offered a split: `V2CostOffer`
- Split it after: `V2CostSplit`
- Pay from the event: `V2CostPay`
- The host's Costs row ("Groceries $96 · 2 haven't paid") is drawn on `V2NudgeEvent` (Events canvas) and built here.

The event page, the New event form and Home have shipped, so their goldens win for everything these boards don't change (build rule 7). The boards were drawn on Dec 6's event page; the new rows go into today's page as drawn, and every golden that changes is listed under "Look changes".

`V2CostGuestWeb` is `money-2`'s.

**Builds**

1. **Cost per person on the form.** One optional row, "Cost per person", under Repeats on New event and Edit event. Tapping it opens a sheet with the amount field the cost form already uses (Motion 10). It reads "About $15". Clearing it removes it. The host sets it; nobody else can.
2. **The cost before you answer.** On the event page the host line reads "Hosted by Jordan · about $15 each", and with no cost added yet the Costs row reads "About $15 each · Jordan's estimate". It shows to everyone who can see the event, before and after they answer, and on Home's event card nothing changes.
3. **The split offer.** From the morning after the event (once its day has ended in its time zone), the host's Home shows a card: "Split the cost?", "8 people came. Add what you spent and it's split evenly among them.", Split it and Not this time. It stays for 3 days, until the host splits or says Not this time, or until anyone adds a cost to the event. It shows only to the host, and only for an event where at least one other person was Going.
4. **Split it.** Opens "Split the cost": what it was for, the total, and "Who came · 8": the host (Paid) and everyone who was Going, members and guests who have an account, each with their share. Tapping someone leaves them out and the shares divide again (Motion 31: each amount fades to its new value, never counts up). The button reads "Split $120 among 8". It adds one cost with the host as payer, exactly as Add expense does today: even shares, the payer's row born paid and carrying the leftover cents, and the `expense_new` push to everyone in it.
5. **Your share from the event.** The Costs row reads "Turkey and groceries $120 · you owe Jordan $15". Tapping it opens a sheet: "You owe Jordan $15.00", Pay with Venmo and Pay with Cash App (each opens the app with the amount filled in), Copy Jordan's Zelle, and Mark as paid (Motion 6), with undo as today. A share already paid reads "Paid" in the row. With several costs on the event, the row reads the total you owe for it and the sheet lists each.
6. **The host's Costs row.** For the host it reads "Groceries $96 · 2 haven't paid", and tapping it opens the cost as today.
7. **Everything else stays.** The Money tab, Add expense, balances, Settle up, Owed to you and their nudge work as today, and a split from the event shows there like any other cost.

**Tables:** no new ones. `events` gains `cost_per_head_cents` (the estimate, in cents, never a float, at most `expense_amount_max_cents`) and `split_offer_closed_at` (when the host split, said Not this time, or a cost was added). New server functions `my_split_offers` (the caller's open offers, with who came) and `close_split_offer`, added to `docs/names.json`. `create_event` and `update_event` take an optional cost per person, and today's calls keep working for phones on 1.5. A trigger on `expenses` closes an event's offer when a cost is added.

**Motions:** Motion 31 · Splitting the cost (new to the app, approved Dec 6, already in `design/motion/MotionSplit.dc.html`). Reused as built: Motion 10 (the cost-per-person sheet, the split screen, the pay sheet), Motion 6 (Mark as paid), Motion 11 tile 4 (press-down on Split it, Not this time and the pay rows), Motion 13 tile 6 (the offer card pops in on Home like a badge). Not this time and a split take the card away with the fast crossfade every motion falls back to. Under Reduce Motion, Motion 31's amounts crossfade.

**Not yet:** uneven splits, plus-ones as their own shares, netting across events, partial payments, a guest on the web in a split or seeing their share (`money-2`), Split it from a chat message (Chat piece 4) and the cost card in the chat (Chat piece 5).

**Done when**

1. An estimate set on New event shows on the event page, beside the host's name and in the Costs row, to someone who hasn't answered yet. Editing it changes it everywhere; clearing it removes it.
2. The morning after the event, the host's Home offers the split, and its list is exactly the people who were Going (members and guests with an account) plus the host. Nobody else's Home shows it, and an event where nobody else was Going offers nothing.
3. Leaving someone out divides among the rest, and the shares add up to the total to the cent, the host's row carrying the leftover.
4. Not this time, a split, or a cost added by anyone takes the offer away, on every phone the host uses, and it doesn't come back.
5. A member's share opens from the Costs row: Venmo and Cash App open with the amount filled in, Zelle copies the handle, and Mark as paid and undo change the Money tab's balances the same way.
6. The host's Costs row counts the people who haven't paid, and the count drops as they pay.
7. The access tests prove: anyone who can see the event reads its estimate, only its host sets it; only the host reads their offers and closes them; nobody writes either from the table.
8. A phone still on 1.5 opens the event and its costs as before, and its New event and Edit event calls still work.
9. Each screen matches its light and dark board, at the smallest phone and the largest text size, with goldens for each new state.

## Decided

Defaults I picked so the plan is complete. Caleb's yes to the plan says yes to these; any can be changed.

1. **The guest's half waits (`money-2`).** Sprint 21's guest lines (the estimate and a share on the guest's web page, a web guest in a split, only the host marks a guest's share paid) need the guest server code PR 90 rewrites and the guest page Sprint 18 Part C owns, and `expense_shares` pointing at a web guest needs care for 1.5 phones that read it. Doing it now would mean reworking PR 90. `money-2` follows Sprint 18. Guests who have claimed an account are in splits from this piece.
2. **Naming:** the feature is Money, this piece `money-1`, its plan `docs/sprints/money-1-plan.md`, its branch `money-1/event-costs`, its pull request "Money piece 1 · Money in the event". No sprint tag; it ships in the next release once Caleb has checked it on phones. The tools already accept the name (`/sprint money-1 A`).
3. **One branch for the whole piece,** as Chat pieces 1 and 2 were: Parts A to C are built in order on `money-1/event-costs` and open one pull request into `dev`, so Caleb tests the whole piece once. The Close goes on `money-1/close`.
4. **Who came** means Going when the event's day ended: members, and guests who have claimed an account. Maybe and no answer are out. Each person is one share; plus-ones aren't counted.
5. **The offer** shows for every event the host made with at least one other person Going, not only ones with an estimate, from the end of its day for 3 days. Any cost added to the event closes it, so it never doubles a cost someone already added. The closed state is on the server, so it doesn't come back on another phone.
6. **The estimate isn't a bill.** It never makes a cost, a share or a push, and changing it tells nobody. It is "about"; the split uses what the host actually spent.
7. **The split is Add expense,** filled in from the event: the same server function, the same push (`expense_new`), the same rounding. No new push kind.
8. **Error codes** continue from Chat piece 2's (`RD071` was next on Dec 13; the schema part takes the next free one). Migrations take timestamps after Chat piece 2's last.
9. **PR 90 (held):** before it merges, its migrations take timestamps after this piece's too. Nothing else in it changes because of this piece.
10. **Testing,** as Caleb set on Dec 13: the full suites run on GitHub; the thread runs the tests for what it changed, `flutter analyze` and `scripts/check_all.py`, and makes goldens locally.

## Parts

| Part | What it builds | Branch | Starts after | Done when lines |
| --- | --- | --- | --- | --- |
| A | Schema and server: the two columns, the offer functions and trigger, the event functions' new argument, access tests, names | `money-1/event-costs` | PR 93 merged and this plan approved | 7, 8 (server) |
| B | Cost per person and paying from the event: the form row, the event page lines, the pay sheet, the host's Costs row | `money-1/event-costs` | A | 1, 5, 6, 8 (app) |
| C | The split: the offer card on Home, Split the cost, Motion 31 | `money-1/event-costs` | A (can go beside B: no shared files) | 2, 3, 4 |
| Close | Checks on everything together, phone steps, the note and the hand-off | `money-1/close` | the pull request merged into `dev` | 9, all on `dev` |

### Part A · Schema and server

- **Builds:** the server side of Builds 1 to 4 and 6.
- **Screens and boards:** none.
- **Owns:** one new migration in `supabase/migrations/`, its tests in `supabase/tests/`, `docs/names.json`, and the spec rows in `docs/spec/v1-feature-spec.md` as Caleb's edit (approving this plan says yes to that edit).
- **Leaves alone:** `send-push` (no new push kind), `supabase/functions/guest/` (PR 90's).
- **Gives the other parts:** `events.cost_per_head_cents`; `create_event` and `update_event` with an optional `cost_per_head_cents`; `my_split_offers()` returning each open offer's event, its total so far (zero) and who came (id, first name, avatar); `close_split_offer(event_id)`; the error codes it adds.
- **Done when:** 7, and 8's server half (the 1.5 calls in a test).
- **Notes:** follow `.claude/rules/supabase.md`. Who came reads `rsvps` and claimed `event_guests` through the same helpers the guest list uses (`event_people`), never a copy of the membership subquery. The estimate follows `expenses.amount_cents`' rules.

### Part B · Cost per person and paying from the event

- **Builds:** 1, 2, 5 and 6, and 7 (nothing else breaks).
- **Screens and boards:** `V2CostCreate`, `V2CostEvent`, `V2CostPay`, and the Costs row on `V2NudgeEvent`, each with its dark twin.
- **Owns:** the cost-per-person row and sheet in `lib/features/event_form/` (new files, plus the form's field list); in `lib/features/event/`, the host line in `event_details.dart`, `event_costs_card.dart`, `live_event_costs.dart`, `open_event_cost.dart`, and a new pay sheet; the event's money reads in `lib/features/money/`.
- **Leaves alone:** `whos_coming_card.dart` (Nudges adds its button there), the Money tab's screens, `lib/features/home/`.
- **Gives the other parts:** the pay sheet, reusable from a chat card (Chat piece 5).
- **Done when:** 1, 5, 6, and 8's app half.
- **Notes:** the pay links reuse `lib/features/money/pay_link_actions.dart`; Mark as paid reuses the Settle up controller. Amounts are cents to the end; words come from the strings file.

### Part C · The split

- **Builds:** 3 and 4.
- **Screens and boards:** `V2CostOffer`, `V2CostSplit`, Motion 31 (`MotionSplit`), each with its dark twin.
- **Owns:** a new `lib/features/split/` (the offer card, Split the cost, its controller and repository), and the card's slot in Home's list.
- **Leaves alone:** `lib/features/expense_form/` (Split the cost calls the same repository method Add expense does; it doesn't change the form), `lib/features/event/`.
- **Gives the other parts:** Split the cost, opened with an event and an optional amount and note, which Chat piece 4's Split it reuses.
- **Done when:** 2, 3 and 4.
- **Notes:** the share maths lives in one place, shared with the cost form's split, and has a test that every total from 1 cent to the maximum among 1 to 30 people adds up.

### Close

Starts once the pull request is merged into `dev`. One thread, `/sprint money-1 close`:

- the full checks on `dev` (GitHub CI);
- `/rls-audit` for the migration, and a `reviewer` pass over the whole piece against this plan;
- the phone steps, `docs/sprints/money-1-phone-steps.md`, including a phone still on 1.5 against staging;
- `/handoff`: the note `docs/sprints/money-1.md` and `docs/HANDOFF.md` rewritten, naming Chat piece 4 and `nudges-1` as unblocked.
