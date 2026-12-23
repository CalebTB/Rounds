# Chat piece 7 · Part B · Line pages

Built Dec 21, 2026 on `chat-7/line-pages`, cut from `chat-7/groundwork` at `c62e579`, one pull request into `dev`. From `docs/sprints/chat-7-plan.md`, Part B.

The close folds this note into `docs/sprints/chat-7.md`.

## What was built

Motion 52 · A grey line opens its page over the chat (`MotionChatLineOpens`), Builds 10 to 16.

- **The bring list over the chat** (10). Tapping the item in a grey line pushes `…/chat/<event>/bring?slot=<thing>` over the event chat (Motion 10), with no tab bar, its back reading "Chat".
- **The cost over the chat** (11). The same for a cost, at `…/chat/<event>/expense/<cost>?back=chat`.
- **Back** (12), or a swipe from the left edge, returns to the chat at the same scroll place with the draft kept: the chat stays under the page.
- **The glow** (13). `OpenedGlow` (`lib/features/bring/screen/opened_glow.dart`) scrolls the row into view if it is off screen, then draws Motion 41's ring round it once, starting after `durationBase`. A cost's page doesn't glow (B5).
- **Over a crew chat** (14). Back goes to the event chat, then the crew chat.
- **Reduce Motion** (15). The pages crossfade, with no glow; the row still comes into view, at once.

## What was left out, and why

The glow on a cost's page, part of Builds 13 and Done when 8 in the plan. Caleb took it out on Dec 22, 2026 after trying it on the simulator (B5).

## Schema changes

None.

## Decisions made along the way

B1 to B4 are defaults, waiting on Caleb.

- **B1.** The cost's path uses the app's own `expense/<cost>` where the plan's example says `cost/<cost>`. Deleting a cost closes its page by finding that path, so it works over the chat too.
- **B2.** An event's or date poll's grey line, which only shows to someone who can see the event when its card couldn't be read, keeps its link as built: it opens the event in the tab. The plan says these lines aren't part of Motion 52 and everything else is unchanged.
- **B3.** The ring is drawn behind the list rather than by the row, because a bring row clips itself while it lands.
- **B4.** Nudge on a cost you paid, opened from the chat, still goes to Owed to you in the Money tab and leaves the chat, as it already does from a cost over a crew chat.
- **B5.** Only the bring list glows, on the item the line names. A cost's page opens with no glow (Caleb, Dec 22, 2026). This replaces the plan's Builds 13 and Done when 8 for costs; the motion board still shows it.

## Names added or changed

No tables or server functions. Dart: `AppRoutes.bringOverChat`, `bringSlotQuery`, `expenseOverChat`, `eventChatOf`; `ExpenseBack.chat`; `EventTab.overEventChat`, `isOverEventChat`; `overEventChat`; `OpenedGlow`; `MadeLineReading.overChat`.

## For the other parts

- One file outside the plan's list for this part, and not Part A's: the new `lib/features/event/over_event_chat.dart`, beside `over_crew_chat.dart`.
- Part A: nothing.

## Known bugs and rough edges

B4 above.

## Done-when checks

All in `test/features/chat_plan/line_pages_test.dart`, passed.

| Line | Checked by |
| --- | --- |
| 7 | the push halfway (the page sliding, the chat sinking and dimmed), no tab bar, back "Chat", one glow after the push; an item off the end of a 30-item list comes into view |
| 8 | the same for a cost, with no glow (B5) |
| 9 | Back, and an edge swipe that follows the finger: same scroll place, draft kept; over a crew chat, back to the event chat, then the crew chat |
| 10 | opened from anywhere else nothing glows and back names the event; the event page's, pushes' and the bell's own tests, unchanged |
| 11 (pages) | Reduce Motion: both pages crossfade in place, no glow |
| 12 (pages) | both pages on the smallest phone, the smallest at the largest text, and the largest; the glow looked at in light and dark |

## Phone steps

1. Open an event's chat. Add a bring item from one message (hold it, Add to bring list) and split a cost from another (Split it).
2. Type a few words in the message box and don't send them. Scroll so both grey lines show.
3. Tap the underlined item. The bring list slides in from the right over the chat, with no tab bar and "Chat" as its back. The item glows lavender once.
4. Tap Chat. You are back at the same place, your words still in the box.
5. Tap the underlined cost. It slides in the same way, and nothing glows.
6. Swipe in from the left edge. The page follows your finger, then the chat is back as you left it.
7. Do 3 and 4 once with the keyboard up.
8. From a crew chat, open an event's card, then its chat, and tap a grey line's item. Back goes to the event chat, not the crew chat.
9. Open the bring list and a cost from the event page. Both open as before, with the tab bar and no glow.

## Checks

- `flutter analyze`: no issues.
- `python3 scripts/check_all.py`: clean.
- `flutter test`: the new tests, and those of chat plans, the bring list, costs, the event page's cards, chat cards and the pushes and bell rows that open them: all passed.
- Goldens: every bring list, cost and chat golden passes unchanged. No look changes.

The full suite runs on GitHub.
