# Chat piece 6 · Suggestions

Dates: Dec 15 to 16, 2026. Status: built and merged into `dev`; waiting on Caleb's phone steps. A piece has no sprint tag: it ships in the next release once Caleb has checked it on phones. This is the last of the Chat feature's six pieces.

Plan: `docs/sprints/chat-6-plan.md`, approved by Caleb on Dec 14, 2026 (11:00 PM Central), with `docs/sprints/chat-4-6-together.md`. Parts A and B were built side by side on their own branches and joined onto `chat-6/suggest` for one pull request, [PR 102](https://github.com/CalebTB/Rounds/pull/102), merged into `dev` on Dec 15 (11:28 PM Central), after pieces 4 and 5 and Nudges piece 1. Part notes:

- Part A · The chips and Motion 44: [`chat-6-part-a.md`](chat-6-part-a.md) (`chat-6/chips`)
- Part B · The host's "haven't answered" row: [`chat-6-part-b.md`](chat-6-part-b.md) (`chat-6/host-row`)

PR 102 also carries Caleb's simulator fixes for pieces 4 to 6 (Dec 15). After it, the crew chat's + (Caleb, Dec 16) came in its own pull request, [PR 107](https://github.com/CalebTB/Rounds/pull/107), merged Dec 15 (11:42 PM Central). Two fixes found on the way went in on their own: [PR 105](https://github.com/CalebTB/Rounds/pull/105) (Reduce Motion on iPhone) and [PR 106](https://github.com/CalebTB/Rounds/pull/106) (the host is Going). The one close for pieces 4, 5 and 6 is this note's last sections, with `chat-4.md`, `chat-5.md` and the phone steps [`chat-4-6-phone-steps.md`](chat-4-6-phone-steps.md), on `chat/close-4-6`.

## What was built

From the three boards, their dark twins and Motion 44 copied into `design/` by Part A's "Design:" commit (95efd20):

- **A chip under your message** (`V2ChatSuggest`, Part A, Builds 1). Once your message has sent, piece 4's reader reads it; if it finds a plan, a chip rises under it (Motion 44) with × Not now beside it, on your phone only. As built after Caleb's Dec 15 call:
  - in an event's chat: "I'll bring chips" offers **Add to bring list** (bring list on), an amount offers **Split it**;
  - in the crew chat: two or more days offer **Start a date poll**, one day offers **Make it an event**.
- **At most two** (`V2ChatSuggestMore`, Builds 2), in the order the message says them.
- **A tap opens the filled form** (Builds 3), exactly as the hold menu's action does; what's made lands as the grey line or card.
- **When chips go** (Builds 4). Using one takes it away and leaves the other. Not now fades them all (Motion 44). Your next message, leaving the chat, or making a plan from that message's hold menu clears them.
- **Only you see them** (Builds 5). Only on the phone that sent the message, under your newest message. Nothing is stored or sent.
- **Who hasn't answered, on the host's card** (`V2ChatCardWaiting`, Part B, Builds 6). On piece 5's event card the host sees the faces, "3 haven't answered", "One push each. Rounds asks politely." and **Nudge 3**. Nudge calls Nudges piece 1's `nudge_all(event_id, asks => {answer})`, then reads "Nudged today · You can nudge again tomorrow." (Motion 32). Tapping the words opens Who hasn't over the chat. Host only, only while someone hasn't answered, only before the event starts.
- **The crew chat's +** (PR 107, Caleb, Dec 16). It offers Make an event ("Lands in the chat for RSVPs"), Start a date poll ("Friends vote on the day"), Ask who's free and Poll. Each opens its usual form for the crew, with no banner; once sent, the event's or poll's live card sits at the bottom of the chat. An event's chat + still offers Poll alone.

## What was left out, and why

- Everything on the plan's "Not yet" line: AI suggestions, suggestions to anyone but the sender, a "haven't voted" row on the date poll card, other languages.
- **No server change for the chips or the row.** Everything the row calls is Nudges piece 1's. PR 107 adds one server function (below).
- **Motion 45 for the crew chat's +.** There is no message to glow under, so the card arrives like any new row and the chat scrolls to it (PR 107).

## Schema changes

| Migration | Adds | Changes |
| --- | --- | --- |
| `20261216060000_chat_made_in_crew_chat.sql` (PR 107) | `mark_made_in_crew_chat(group_id, made_kind, made_id)`, security definer: the same `event_made` / `poll_started` line with no `source_id` | `group_messages_made_line_known` lets those two lines leave `source_id` out; both made-line rules rewritten so a missing key fails (piece 4's let it pass) |
| `20261216050000_host_going.sql` (PR 106) | trigger `events_host_going` on `events`, function `host_is_going()`: a scheduled event's creator gets a Going reply when it's made | none |

No new error codes (`mark_made_in_crew_chat` reuses RD006, RD074, RD076, RD077). The next free code is **RD085**.

## Decisions made along the way

**Caleb's**

- Using one suggestion leaves the other; Not now or a new message clears both (Dec 14, with the plan).
- **Event chats stay about their event** (Dec 15): chips and the hold menu offer only Add to bring list and Split it there; Start a date poll and Make it an event are the crew chat's. Event chats keep the + menu's Poll.
- **The crew chat's + gets Make an event and Start a date poll,** landing as cards (Dec 16, "Yes, as a card in the chat").
- **The host is Going on every event they make,** repeats included (Dec 15, PR 106). Events made before it keep what the host had.
- **The Events list not updating live is fine for now** (Dec 15).

**Part A**

- **A1.** Chips show only for a message this phone saw waiting to send.
- **A2.** A chip goes once its form makes something; backing out leaves it.
- **A3.** Chips clear once your next message has sent; typed offline, the old chips stay until it goes.
- **A4.** Chips use piece 4's stroke-2 icons at 16 pt (the board draws 2.2).
- **A5.** The gap above the chips is the screen board's.
- **A6.** Not now fades the chips while their row folds, so the thread moves once.
- **A7.** Chip order follows where each was said.
- **A8.** Whether the bring list is on is read when the message is read.
- **A9.** `ChatSuggestAmounts` is imported directly, not from `theme.dart`.

**Part B**

- **B1.** The row's faces and count come from `event_waiting`, not the card.
- **B2.** The row reads the list again when the card's counts change, keeping the old one on screen meanwhile.
- **B3.** Tapping the words pushes Who hasn't over the chat, on a route under the chat's own path (fixed after a crash on the simulator, 9b1a475 and 27ca92f), so Back returns to the chat.
- **B4.** When Nudge comes back later the same day, it says "You can nudge again at 11 PM."
- **B5 / B6.** If everyone already had an answer nudge in the last 24 hours, the row reads "Nudged today" and Nudge sends nothing.
- **B7.** A too-soon Nudge shows no toast; nobody left and the event having changed each get their own toast.
- **B8.** A failed read shows no row.
- **B9.** At the largest text on a small phone, the button or chip drops under the words.
- **B10.** Motion 32 on the card: the button settles into the chip; Reduce Motion crossfades.
- **B11.** Faces use the shared avatar stack at xs (overlap space-1; the board draws space-2).

**PR 107**

- Same line as a plan from a message, less its source, at its own time at the bottom.
- Labels reuse "Make an event" and "Start a date poll" with a line under each.
- A line that can't be written is retried as the hold menu's is (`MadeMarker`).
- Who's it for has no "Just a guest list" there.

**PR 106**

- A definer trigger, so it works however the event is made (the app, a headcount, a message, the crew chat's +, repeats, the website's `web_create_event` in PR 90).
- Date polls get nothing until a day is picked (`pick_poll_day` already makes the host Going).
- The website's guest page counts the host in "going".
- Existing events aren't backfilled.

## Names added or changed

In `docs/names.json`, under server functions: `mark_made_in_crew_chat`, `host_is_going`. No table, tab or rename. Strings `chatSuggestEvent`, `chatSuggestNotNow`, `chatSuggestOnlyYou`, ten starting `hostRow`, and the crew + menu's two lines.

## Look changes

From PR 102: new goldens `V2ChatSuggest`, `V2ChatSuggestMore`, `V2ChatCardWaiting`, light and dark; the host row's own goldens in `test/features/chat_cards/goldens/`; and the simulator fixes' changes to `MvpChatMenu`, `MvpChatMenuOwn`, `V2ChatHold`, `V2ChatHoldOwn`, `V2ChatHoldPlan` and `V2ChatCardGone`, light and dark. From PR 107: `V2ChatAddMenu` / `DarkV2ChatAddMenu` (the crew chat's + has four rows). From PRs 105 and 106: none. The close changes no golden.

## Known bugs and rough edges

- The thread is a lazy list: scroll far enough up that your newest message leaves the screen, and its chips are forgotten.
- The reader is English only.
- The row decides "before it starts" when it draws; a card left open across the start keeps its row until something redraws it. The server still sends only to who hasn't answered.
- `V2ChatSuggest`, `V2ChatHoldPlan`, `V2ChatCardGone`, `V2ChatMadeLines` and `V2ChatAddMenu` in `design/` predate Caleb's Dec 15 and 16 calls. The Chat canvas has the redrawn boards; copying them in is a "Design:" commit Caleb asks for. Until then `design/` and the goldens disagree on those five boards.
- **Found on the simulator (Dec 15), not reproduced:** Send once went out with half a message, and sometimes needed two taps. Pieces 4 to 6 didn't touch the composer or the outbox (the close's review checked: `chat_thread_controller.dart` and the send path are unchanged), so it's likely the simulator's keyboard. One real-phone step checks it (phone steps 10).

## Done-when checks

1. **Passed** in `test/features/chat_suggest/suggest_chips_test.dart` (each kind under the sender's message, none on a friend's or one sent before the chat opened), with each chip now in its own chat. Caleb tried it on two simulators on Dec 15. **Not run:** real phones (phone steps 10).
2. **Passed** in `suggest_chips_test.dart` (two in order, one used leaves the other, Not now and another message clear them). **Not run:** real phones (phone steps 10).
3. **Passed** for the chips' side (`suggest_chips_test.dart`: the same `PlanStarter` as the hold menu); the forms and lines are piece 4's (`chat-4.md`). **Not run:** real phones.
4. **Passed** in `suggest_chips_test.dart` and `suggest_actions_test.dart` (no plan, a friend's message, still sending; the crew chat never offers Add to bring list or Split it, and an event's chat never offers Start a date poll or Make it an event).
5. **Passed** in `test/features/chat_cards/host_row_test.dart` against a fake, and on the real server through Nudges piece 1's tests (`nudges_flow_test.sql`: `nudge_all` with `asks`, the 24 hour limit, nudges turned down). Caleb nudged from the card on the simulator on Dec 15 (no push on a simulator). **Not run:** the pushes on real phones (phone steps 11).
6. **Passed** in `host_row_test.dart` ("Done when 6") and `nudges_flow_test.sql` (RD016 with when it comes back). **Not run:** real phones (phone steps 11).
7. **Passed for the goldens:** the three boards, light and dark, match on `dev` (CI's board-shot suite); the chips and the row are checked on the smallest and largest phones at the largest text in widget tests (`suggest_motion_test.dart`, the row's goldens at 320 points). **Not run:** real small and large phones (phone steps 9). The `design/` copy of `V2ChatSuggest` is out of date (above).

The crew chat's + (PR 107) isn't on the plan's list; its checks are `start_in_crew_chat_test.dart`, `crew_plus_test.dart` and `chat_made_in_crew_chat_test.sql` (38), and phone steps 13.

## Checks at the close

On `dev` at `81aeb88` (PR 107 merged, with every Chat 4 to 6 pull request and PRs 104 to 106 in it), on `chat/close-4-6`:

- **GitHub CI** on the push to `dev` at `81aeb88` (run 49728574651): every job passed. That covers the full Flutter suite in eight parts with the board shots, the migrations and access tests on the real local stack with `db lint` and the security advisors, the Edge Function tests and the Android build. Every earlier push to `dev` for these pieces (PRs 100 to 107) was green too.
- `python3 scripts/check_all.py`: clean (names, refs, 1,936 Dart files, release guards, push words, 182 built boards).
- **Database tests** on a scratch Postgres 16 with pgTAP (no Docker in the cloud thread): all 96 files pass, 4,262 tests.
  - **The file reported failing on `dev` before PR 106** was `events_text_rules_test.sql` (2 of 39: "an address with nothing that shows is refused" and its count). It fails only on the scratch stand-in, never on CI's real stack. The stand-in's database used the `C.UTF-8` locale, where a no-break space (U+00A0) isn't `[[:space:]]`, so an address of a no-break space and a zero-width space slipped past `events_address_shows`. Supabase's Postgres counts it as space. With the stand-in's database made with ICU (`en-US`), the file passes. Nothing in the app or the migrations was wrong.
- **`/rls-audit`** (the `rls-auditor` subagent, on the scratch Postgres, scoped to `20261215051500`, `20261215053000`, `20261216050000` and `20261216060000`): **no must-fix.**
  - Every public table has row-level security and a policy; the four migrations add no table.
  - All seven new definer functions pin `search_path`, check the caller (RD001), and none runs for `anon`. The two helpers and `host_is_going` run for nobody but the owner.
  - A made line can't be forged: nobody writes a chat row directly, and `mark_made_*` need the caller to have made the thing, in the chat's group, within 10 minutes, once. The rewritten check rules refuse a missing key.
  - `chat_card_events` returns nothing for an event the caller can't reach, and leaves the caller's blocked people out of every count, face and Can.
  - `host_is_going` writes only the creator's own Going, only on a scheduled event that reaches them.
  - **Two should-fix, both open questions for Caleb, neither new in kind:** Realtime sends a deleted `date_poll_votes` row to any listener as its key alone (two ids, no answer), as `rsvps` and piece 1's reactions already do; and a direct read of `date_poll_votes` still shows a blocked person's vote (only the card hides it), as for `rsvps`.
  - Not observed here: Realtime delivery, PostgREST and real sign-in tokens.
- **`reviewer` pass** over the three pieces against their plans: **no must-fix.** Nothing from a "Not yet" line was built; every piece board has light and dark goldens and its `docs/built-boards.json` entry; no hard-coded values, fixed sizes or widgets calling Supabase; Reduce Motion handled in Motions 44 and 45; Caleb's Dec 15 and 16 calls match the code. Should-fix, each now in the open questions: the `V2ChatMadeLines` golden still draws event and poll lines in an event's chat; a message that already made something can make again (the server guards the thing made, not the message); `plan_event` / `calendar_add` and `plan_poll` / `calendar_days` are the same drawings at stroke 2 and 2.2; and five boards in `design/` predate Caleb's calls. The send path wasn't changed by these pieces.
- **The planned boards on the Chat canvas stay as drawn.** A board becomes an app screenshot only after the release that ships its screen (`docs/board-shots.md`); these pieces' entries in `docs/built-boards.json` have `shipped` unset until 1.6.0.
- **Branches left on GitHub** for Caleb to delete (all merged, or holding nothing `dev` needs): `chat-4/groundwork`, `chat-4/server`, `chat-4/hold-menu`, `chat-4/forms`, `chat-4/actions`, `chat-5/server`, `chat-5/card-views`, `chat-5/live-cards`, `chat-6/chips`, `chat-6/host-row`, `chat-6/suggest`, `chat-6/plus-menu` (each fully in `dev`); `chat-4-6/try` (merge commits only, the same files as `dev`); `chat-4/sim-shots` (one commit of simulator screenshots and recordings for PR 100, never meant to merge).

## Where the next piece picks up

1. **Real phones** (Caleb): `chat-4-6-phone-steps.md`, with the Chat 1 and 2, Money 1 and Nudges 1 steps, against staging. Then a 1.6.0 release can carry them all.
2. **Sprint 18 · The website** (Caleb, Dec 13: after Chat): PR 90 is held. Before it merges, its migrations take timestamps after `20261216060000`, its `rate_counts_kind_known` keeps every Chat kind, its definer list in `crew_access_test.sql` is merged, and its tests count the host's Going (PR 106).
3. **A "Design:" commit** for the five Chat boards Caleb redrew on Dec 15 and 16, when he asks for it, with `V2ChatMadeLines`' golden remade to match (event and poll lines out of an event's chat).
