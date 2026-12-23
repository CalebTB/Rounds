# Chat piece 7 · Smoother chat moments · the plan

Approved by Caleb on Dec 21, 2026 (6:59 PM CT, "Approve, aim for 1.6.0" on the approval card): 1.6.0 carries it if both parts merge before release prep starts, with only the chat phone steps re-walked; otherwise it goes in the next release.

Written by Claude on Dec 19, 2026 (late evening, Central), in the thread "Plan the chat motions build", from the two motions Caleb approved that evening on the Chat canvas (https://claude.ai/artifact/ec6fc588-8b42-4b41-a008-cae064f08283, Motion page, row "Smoother chat moments") and the repo on `dev` at `97ef47b`. Caleb made these calls:

- Dec 19, 10:24 PM CT: "i think what we have right now is fine! i do like motion 51 proposed, and like motion 52 proposed". So **Motion 51 and Motion 52 are built as proposed. Motion 50 is not taken**: opening a card into its event stays as built, the keyboard case included.
- Motion 52 knowingly replaces his Dec 15 call that the bring list opening under Home was fine.

## The piece

**Goal:** cards and grey lines in a chat stop jumping. A card is simply there when you open or scroll a chat, a new one opens its own room as it rises in, and a grey line's bring item or cost slides in over the event chat with Back returning to the chat.

**Needs first:**

1. Nothing to build against: no server change, no migration, no open pull request. It doesn't wait on PR 133 (a migration and database tests only) or on "Clear leftovers between accounts" (no PR yet). If that work lands first and touches `chat_thread_controller.dart`, Part A merges `dev` in before its pull request.
2. The two motion boards get copied from the Chat canvas into `design/motion/` and listed in `design/INDEX.md` as Motion 51 and Motion 52, as a "Design:" commit (Part G). **Approving this plan says yes to that commit.**

**Screens:** no new screens. The cards (`V2ChatCardRsvp`, `V2ChatCardPoll`, `V2ChatCardGone`, `V2HeadcountDone`) and the bring list and cost pages keep their boards and goldens. The two motion boards:

- Motion 51 · A card settles into the chat: `MotionChatCardSettles` (Today / Proposed, light and dark)
- Motion 52 · A grey line opens its page over the chat: `MotionChatLineOpens` (Today / Proposed, light and dark)

**Builds**

Motion 51 · A card settles into the chat (crew chats and event chats):

1. **No grey line first.** An `event_made` or `poll_started` line the reader can see the event of shows only as its card. The grey line no longer shows while the card is read, so the "line, then card, then the chat jumps up" swap is gone.
2. **Cards are read with the thread.** When the chat reads a page of messages (opening, older pages, each read again), it reads the cards in that page in the same go with `chat_card_events` (up to 50 ids a call, so a 100-message page takes at most two calls). A page shows once its new cards are read too, waiting at most `LoadingTiming.quietFor` (300 ms); a card still being read after that shows its skeleton.
3. **Kept while the chat is open.** Cards read are kept for as long as that chat is open, so a card scrolled away and back is already drawn. It doesn't read again or swap when it comes back; it stays live through the changes it hears (Motion 42 as built), and a change missed while it was off screen lands with Motion 42 when it is next read. Closing the chat lets them go, so nothing carries to another chat or another account.
4. **A skeleton holds the card's size.** A card still being read shows a skeleton in the card's frame at the card's full size, and its words crossfade in (Fade, `durationFast`) with nothing above or below moving.
5. **A new card rises into its room.** A card that arrives while the chat is open, from a friend or from you, arrives as a message does (Motion 21): its room grows under the message it came from (Grow, `durationBase`, Settle) so the chat glides up, and the card rises into it (Rise, `durationFast`, starting `durationFast` in). Reading further up, it takes its room at once below the view, which keeps its place, and counts on the "new" pill, as rows do today.
6. **Made by you.** From the + menu or a held message: the form slides away (Motion 10), then the card lands under the message as in Builds 5, and the message glows once (Motion 45's glow, as the grey line does today).
7. **The headcount's event card** in a crew chat (`HeadcountEventCard`, the same card) is read with the thread and kept the same way, so it no longer pops in after the chat opens. Motion 43 (the headcount turning into the event) is unchanged.
8. **The grey line stays** for anyone who can't see the event (a circle they aren't in): no name, no link, as today. Older phones are unchanged. A card whose read fails shows its skeleton for the quiet wait, then the grey line, and is read again with the next change or the next read of the thread.
9. **Reduce Motion:** a new card takes its room at once and fades in (`durationFast`); the skeleton's words crossfade as above.

Motion 52 · A grey line opens its page over the chat (event chats):

10. **The bring list over the chat.** Tapping the underlined item in "You added **chips** to the bring list" pushes the event's bring list over the event chat (Push, Motion 10, `durationBase`), the chat sinking back and dimming behind it, on the chat's own stack: no tab bar, and its back reads "Chat".
11. **The cost over the chat.** Tapping the underlined cost in "Sam split **Pizza** · $48" pushes that cost's page the same way, back reading "Chat".
12. **Back returns to the chat as you left it.** Back, or a swipe in from the left edge following the finger, slides the page away (Motion 10) to the chat at the same scroll place, with the draft still in the box. It no longer goes to Home.
13. **What you tapped glows once.** On the bring list the item from the line is scrolled into view if it is off screen and glows once with Motion 41's glow (Fade, `durationSlow` twice, starting after `durationBase`, once the push has settled). On a cost's page its summary at the top (what it was for and the amount) glows the same way.
14. **Inside a crew chat too.** An event chat opened over a crew chat works the same: the page slides over the event chat, Back returns to the event chat, and Back again to the crew chat.
15. **Reduce Motion:** the page crossfades in and out (the fast crossfade); no glow, as Motion 45's glow has none.
16. **Everywhere else is unchanged.** The bring list and costs open as built from the event page, Money, pushes and the bell. Event and date poll lines have no link of their own here: the reader who can see them gets the card (Builds 1).

**Tables:** none. No migration, no new server function, nothing new in `docs/names.json`.

**Motions:** new: Motion 51 · A card settles into the chat, and Motion 52 · A grey line opens its page over the chat. Reused as built: Motion 10 (push and back), Motion 21 (a row's room grows as it arrives), Motion 41 (the glow), Motion 42 (live counts and the poll-to-event crossfade), Motion 45 (a plan lands under its message). Under Reduce Motion each is the fast crossfade. Motion 50 is not built.

**Tour:** no change. No control a stop points at moves, is renamed or removed (the crew chat and reply stops stay where they are).

**Not yet:** Motion 50 (a card growing into its event with the keyboard up; Caleb, Dec 19: as built is fine); cards for bring list items or costs (still grey lines, Dec 14); grey lines in a crew chat opening over it (bring and cost lines are only in event chats); reading every card in a chat up front beyond the pages read.

**Done when**

1. Opening a crew chat or an event chat with event and date poll cards shows each card drawn (or its skeleton at full size); no grey line shows first and nothing in the thread jumps.
2. Scrolling up past cards and back down shows them already drawn, with no read and no swap; a friend's answer still lands live on a card in view (Motion 42).
3. A friend making an event while you are at the newest: its room grows and the card rises in under their message, the chat gliding up, with no grey line first. Reading further up: it takes its room below the view, your place holds, and the pill counts it.
4. Making an event or a date poll from the + menu or a held message: the form slides away, the card lands under the message, and the message glows once.
5. Someone outside the event's circle reading the same chat sees the grey line with no name and no link; a card whose read fails falls back to the grey line after the quiet wait.
6. The headcount's event card in a crew chat is drawn when the chat opens, and Motion 43 still plays when a headcount becomes its event.
7. In an event chat, tapping the bring item in a grey line slides the bring list in over the chat with no tab bar and back reading "Chat"; the item is in view and glows once.
8. Tapping the cost in a grey line slides its page in the same way, back reading "Chat", its summary glowing once.
9. Back, or a swipe from the left edge, returns to the chat at the same scroll place with the draft kept; from an event chat over a crew chat, Back goes to the event chat, then the crew chat.
10. The bring list and costs still open as before from the event page, Money, pushes and the bell.
11. Under Reduce Motion: a new card takes its room at once and fades in; a line's page crossfades in and out with no glow.
12. Light and dark, on a small and a large phone and at the largest text size: the cards, their skeleton and both pages hold, and no existing golden changes unless its pull request lists it under "Look changes".

## Decided

- Motion 51 and Motion 52 as proposed; Motion 50 not taken (Caleb, Dec 19, 10:24 PM CT).
- Motion 52 replaces the Dec 15 call that the bring list opens under Home (Caleb, Dec 19, knowingly).
- **Default:** this is **Chat piece 7** (`chat-7`), "Smoother chat moments", so it runs through `/sprint chat-7 <part>`, its plan is `docs/sprints/chat-7-plan.md` and the hooks protect it once committed (they know a piece by its name and number). Branches `chat-7/<topic>`. No `sprint-<n>` tag. Pull request titles "Chat 7 · Part A: cards settle" and "Chat 7 · Part B: line pages".
- **Default:** both parts run side by side, **each with its own small pull request into `dev`** and no join: they share no file, and each can be checked on a phone alone.
- **Default:** cards are read per page of messages, in the same go as the page, rather than one read per card as today. That is fewer calls to the server, and it is what lets a card be there when the chat opens. The kept cards belong to the open chat and go when it closes.
- **Default:** a page waits for its cards at most `LoadingTiming.quietFor` (300 ms, the app's quiet wait) before it shows with skeletons, so a slow card never holds the chat back.
- **Default:** a kept card scrolled back into view isn't read again; it stays live through the changes it hears while in view. A change missed while it was off screen shows with Motion 42 on the next read of the thread.
- **Default:** the skeleton is the card's own frame with skeleton bars in place of words, at the card kind's size (an event card's rows, or a date poll's first four days, as the card shows at most four). A poll with fewer days settles to its size with Motion 21's growth, not a jump.
- **Default:** a failed card read falls back to the grey line after the quiet wait, as a card read fails today, rather than holding a skeleton.
- **Default:** a cost's page glows its summary at the top, since the page is the cost itself (the board says the cost glows).
- **Default:** the line's pages sit under the event chat's own path (for example `…/chat/<event>/bring` and `…/chat/<event>/cost/<cost>`), on the router's root navigator, as Who hasn't over an event chat already does (Chat piece 6). Their back reads the existing "Chat" string, so no new strings are expected.
- **Default:** the glow on the bring list is its own small widget using Motion 41's tokens (`lavender`, `ChatReplyAmounts.glowSpread`, `durationSlow` twice), rather than reshaping `ChatJumpGlow`, which Part A's area sits next to.
- Testing as on Dec 13: full suites on GitHub; each thread runs only its own tests, `flutter analyze` and `scripts/check_all.py` locally.

## Parts

| Part | What it builds | Branch | Starts after | Done when lines |
| --- | --- | --- | --- | --- |
| G | Groundwork: commit this plan and the two motion boards, with their `design/INDEX.md` rows | `chat-7/groundwork` | this plan approved | none |
| A | Motion 51: cards read with the thread, kept, skeleton, rising in | `chat-7/card-settle` | G pushed | 1 to 6, 11 (cards) |
| B | Motion 52: bring list and cost over the event chat, Back to chat, the glow | `chat-7/line-pages` | G pushed | 7 to 10, 11 (pages) |
| Close | Checks on both together, phone steps, the piece note and the hand-off | `chat-7/close` | A and B merged into `dev` | 12, all on `dev` |

### Part G · Groundwork

- **Builds:** nothing in the app. One commit, cut from `dev`: this plan unchanged as `docs/sprints/chat-7-plan.md`, `MotionChatCardSettles.dc.html` and `MotionChatLineOpens.dc.html` into `design/motion/`, and their two rows in `design/INDEX.md` under the Chat motions ("Motion 51 · A card settles into the chat (chat)", "Motion 52 · A grey line opens its page over the chat (chat)", each "Approved Dec 19").
- **Owns:** those files.
- **Notes:** done by Part A's thread before it starts; no pull request of its own. Push it, then both parts branch from that exact commit, so both pull requests carry it and merge without a conflict.

### Part A · Cards settle (Motion 51)

- **Builds:** lines 1 to 9.
- **Screens and boards:** `MotionChatCardSettles`; the cards keep `V2ChatCardRsvp`, `V2ChatCardPoll`, `V2ChatCardGone` and their dark twins.
- **Owns:**
  - `lib/features/chat_cards/`: the kept cards for an open chat (a new file such as `chat_room_cards.dart`), `chat_cards_providers.dart`, `chat_card_controller.dart`, `live_card.dart`, and a new card skeleton
  - `lib/features/chat_plan/made_card.dart`, `lib/features/chat_plan/plan_landings.dart`, and a new card landing beside `made_line_land.dart`
  - `lib/features/headcount/headcount_event_card.dart`
  - `lib/features/chat/chat_thread_controller.dart` (a page shows with its cards) and, only if the arrival needs it, `lib/features/chat/chat_arrival.dart` and `chat_thread_view.dart`
  - their tests
- **Leaves alone:** `made_line_text.dart`, `made_line_reading.dart`, `made_line_land.dart`, navigation, the bring list and costs (Part B's); `chat_jump_glow.dart` and `plan_land_glow.dart` (used as built).
- **Gives the other parts:** nothing they need.
- **Done when:** lines 1 to 6, and 11 for cards.
- **Notes:**
  - `ChatCardsRepository.cardEvents` already takes a list (at most 50 ids, RD080); split a page's ids into calls of 50.
  - `chatCardProvider` is per card and `autoDispose` today, which is what makes a card read again and swap on scroll-back. The kept cards should be scoped to the open chat (gone with `chatThreadProvider`), not to the signed-in session, so nothing carries between chats or accounts.
  - `LiveCard` today crossfades from the line to the card in a top-aligned stack (`KeptSwitcher`), which is the height jump. The card's room comes from Motion 21's growth (`ChatArrival`), not from the switcher.
  - Phone check for the pull request: open a crew chat with a few event cards (a test person whose crew chat has some), scroll up and back; have a second phone make an event from a message while you watch; make one yourself from the + menu; then switch on Reduce Motion and make another.

### Part B · Line pages (Motion 52)

- **Builds:** lines 10 to 16.
- **Screens and boards:** `MotionChatLineOpens`; the bring list (MvpBring) and cost (MvpExpense) keep their boards and goldens.
- **Owns:**
  - `lib/core/navigation/app_routes.dart` (the two paths over an event chat) and `lib/core/navigation/app_tabs.dart` (their routes under `_eventChatPage`, which also brings them over a crew chat's event chat)
  - `lib/core/navigation/expense_back.dart` (back reading "Chat") and `lib/features/event/event_tab.dart` (a place over an event chat, so the bring list's back reads "Chat" and Back pops to the chat)
  - `lib/features/chat_plan/made_line_text.dart` and `made_line_reading.dart` (the link pushes over the chat instead of `context.go` to the tab)
  - `lib/features/bring/screen/` (the item to glow, scrolled into view, and a new glow widget) and `lib/features/expense/expense_screen.dart` (the summary's glow)
  - their tests
- **Leaves alone:** everything Part A owns, and the event page's own Bring list and Costs cards.
- **Gives the other parts:** nothing they need.
- **Done when:** lines 7 to 10, and 11 for pages.
- **Notes:**
  - `MadeLineText` today does `context.go(open(_tabRoot(context)))`, which swaps to the tab and drops the chat; `_waitingOverEventChat` in `app_tabs.dart` is the pattern to follow (root navigator, under the chat's path, its own page behind it).
  - The event chat's path already holds the event's id, so the bring list's path needs no second id; the cost's names its own (`cardEventIdParameter` shows how Who hasn't kept the two apart).
  - Phone check for the pull request: in an event chat, type a draft, add a bring item and split a cost from messages, then tap each underlined name; check the slide, the glow, the "Chat" back, the edge swipe, and that the draft and scroll place are still there. Then open an event chat from a crew chat's card and do it once more.

### Close

Starts once A and B are both merged into `dev`. One thread, `/sprint chat-7 close`:

- the full checks on `dev` with both parts in it; no `/rls-audit`, as there is no migration; a `reviewer` pass over both parts against this plan and the two motion boards;
- the phone steps, `docs/sprints/chat-7-phone-steps.md`, from the parts' notes (two phones for Builds 3 and 5);
- `/handoff`: the piece note `docs/sprints/chat-7.md`, and `docs/HANDOFF.md` rewritten.

## Open question for Caleb

**Which release takes it?** It is small, has no server change, and smooths the chat that is new in 1.6. But the hand-off calls Birthday autopilot the last thing 1.6.0 takes, and the 1.6 phone steps are already running on a build of `dev`. Recommended: **aim for 1.6.0** if both parts merge before release prep starts, and re-walk only the chat steps; otherwise it goes in the next release.
