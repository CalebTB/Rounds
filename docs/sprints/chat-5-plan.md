# Chat piece 5 · Live cards · the plan

**Approved by Caleb on Dec 14, 2026** (11:00 PM Central, "Approve all, with Nudges changes" on the thread's card), together with `chat-4-6-together.md` and its two Nudges changes.

Written by Claude on Dec 14, 2026 (evening, Central), in the thread "Draw Chat boards for pieces 4 to 6". It draws on the Chat deep dive, the boards Caleb approved on Dec 14 on the Chat canvas (https://claude.ai/artifact/WCP23Azerp2ccZUAenej62), the `chat-4` plan, and the repo on `dev` at `e8e2c6a`. Caleb made these changes:

- Dec 14 (late): build pieces 4 to 6 **side by side**. See `chat-4-6-together.md`, which goes with this plan.
- Dec 14: **cards only for things you answer.** A new event (its RSVP) and a date poll become cards in the chat. Bring list items and costs stay grey lines that open the full screen, so the chat stays calm. The deep dive's bring list and cost cards are dropped, and so this piece no longer waits on `money-1` for a cost card.

## The piece

**Goal:** an event or a date poll made in the chat shows as a live card where its grey line was. You answer or vote right on the card, and it updates for everyone.

**Needs first:**

1. **Nothing to start**, once this plan is approved. The server part begins at once. The cards begin once Chat piece 4's groundwork (G) is pushed, because they are drawn from piece 4's `event_made` and `poll_started` lines, whose shape and `made_card.dart` slot G sets up. The cards are built against G's fakes, not against piece 4's finished code.
   - This piece's pull request merges after chat-4's, so the lines exist when the cards arrive. It doesn't wait on `money-1` or `nudges-1`.
2. The 4 light boards and their 4 dark twins get copied from the Chat canvas into `design/` and listed in `design/INDEX.md` under a "Chat piece 5" heading, as a "Design:" commit. **Approving this plan says yes to that commit.**

**Screens** (Chat canvas, Planned page, "Chat · live cards · v2"; each with a `DarkV2…` twin in the row below):

- RSVP card: `V2ChatCardRsvp` (not answered, going, can't go)
- Date poll card: `V2ChatCardPoll` (not answered, answered)
- A card whose plan is gone: `V2ChatCardGone` (event cancelled, date poll deleted)
- A card on an older version: `V2ChatCardOld`

**Builds**

1. **The event card.** In place of "Sam made Leftovers lunch" the chat shows a card. It has:
   - "Sam made an event" and the time, the event's name, and its day, time and place
   - Going, Maybe and Can't go, with your answer filled plum
   - faces with "4 going · 1 maybe", and Open

   Tapping an answer saves it as the event page does (Motion 5), and tapping another changes it. Open goes to the event page (Motion 14).
2. **The date poll card.** In place of "Priya started a date poll for Game night" the chat shows a card. It has:
   - "Dana started a date poll", the name, and "Which days work for you? · 7 PM"
   - a row for each day with its date tile, "4 of 9 can", and Can and Can't
   - "6 of 9 answered", and Open

   Your votes are filled plum. Tapping votes as the event's Find a date card does, and tapping again changes it. Open goes to the poll.
3. **Live for everyone.** An answer or a vote from anyone lands on every phone with the chat open: the count rolls and a face drops in (Motion 42).
4. **A poll that becomes an event.** When the host picks a day, the poll card turns into the event card for that day, in place (Motion 42's crossfade), because they are the same event.
5. **One event card.** The card for an event made from a headcount in the crew chat (Chat piece 2's) becomes this same event card, with Going, Maybe and Can't go on it.
6. **A card follows its plan.** If the event is cancelled or the date poll is called off, the card dims. Its name is struck through and it reads "Cancelled. Nothing to answer any more." or "Deleted. Nothing to vote on any more.", with nothing left to tap. The grey line for the cancel stays below it as today.
7. **On your phone, it lands as a card.** Motion 45 from piece 4 unfolds the card in place of the line, under the message it came from.
8. **Who sees what.** Someone who can read the chat but not the event (an event for a circle they aren't in) still sees piece 4's grey line with no name and no link, and no card. Blocked people's answers and votes are never shown or counted, as on the event page.
9. **Older phones.** A phone with piece 4 but not this piece shows the grey line. A phone on 1.5 shows nothing, as with piece 4. A card kind a phone doesn't know still reads "Update Rounds to see this" (`V2ChatCardOld`), as piece 1 set up.

**Tables:** no new ones. `date_poll_votes` joins Realtime, so votes are live. There is one new read, `chat_card_events(event_ids)`. For each event the caller can see, it returns:

- its name, start, place and state (open, polling, cancelled)
- the counts and up to five faces for each answer, and the caller's own answer
- for a poll: each day with its "can" count and the caller's vote, and how many have answered

It goes into `docs/names.json`.

**Motions:** none new. Reused as built: Motion 5 (an answer), Motion 42 (counts and faces landing live, and the poll-to-event crossfade), Motion 45 (the card lands under its message), Motion 14 (Open), and Motion 21 (a card arriving on friends' phones). Under Reduce Motion each is the fast crossfade.

**Not yet:** cards for bring list items or costs (Caleb, Dec 14: they stay grey lines); a card for a Secret Santa; cards on the guest web page; the host's "haven't answered" row and its Nudge (piece 6); answering a card from a push.

**Done when**

1. An event made from a message shows as the event card on every phone in the chat, with the right day, time, place and counts. Answering on the card changes the answer on the event page, and the reverse.
2. A date poll made from a message shows as the poll card. Voting on it changes the poll's Find a date card, and the reverse.
3. A friend's answer or vote lands on the card within a few seconds with Motion 42, and the counts match the event page's.
4. Picking a day turns the poll card into the event card for that day.
5. The crew chat's event card from a headcount is the same card, with answers that work.
6. Cancelling the event, or calling off the poll, dims its card on every phone, with nothing tappable.
7. Someone outside an event's circle, reading the same chat, sees only the grey line with no name, and `chat_card_events` returns nothing for that event to them. A blocked person's answers are not counted or shown. These are proved in the access tests as the seven test people.
8. A phone without this piece shows the grey line, and a 1.5 phone's event chat still opens with no error.
9. Every state matches its light and dark board, on a small and a large phone and at the largest text size, with goldens.

## Decided

Caleb's answers, with the date, and the defaults this plan takes. A build treats these as settled.

- Cards only for things you answer: events and date polls. Bring list items and costs stay grey lines (Dec 14).
- The boards and their defaults, approved Dec 14: a card that dims when its plan is gone, and live updates with Motion 42.
- **Default:** no new message kind. The phone draws the card from piece 4's `event_made` or `poll_started` line, so an older phone simply shows the line. This is calmer than the "Update Rounds to see this" line `V2ChatCardOld` shows, which stays only for a kind a phone doesn't know.
- **Default:** the headcount's event card (Chat piece 2) becomes this card, so the crew chat has one look for an event. Its shipped-to-`dev` goldens change and are listed under "Look changes".
- **Default:** the card's answers and votes use the same server calls as the event page (the `rsvps` write, `vote_on_poll`), so the same pushes, rules and limits apply. Nothing new is written.
- **Default:** a date poll's card shows at most 4 days, then "and 2 more days" and Open.
- **Built side by side (Caleb, Dec 14):** each part in its own thread and branch, joined onto `chat-5/live-cards` for one pull request into `dev`.
- **Default:** error codes RD080 to RD084. Migration timestamps, PR 90 and testing as in `chat-4`'s Decided list. No `sprint-<n>` tag.
- **Default:** the event card and the poll card are one part (B), because they share the card's frame. Splitting them would make one wait for the other.

## Parts

The parts run at the same time, each in its own thread and branch (`chat-4-6-together.md`).

| Part | What it builds | Branch | Starts after | Done when lines |
| --- | --- | --- | --- | --- |
| A | Server: `chat_card_events`, `date_poll_votes` in Realtime, access tests, names | `chat-5/server` | this plan approved | 7 |
| B | The event card (with the headcount's), the date poll card, gone and older states | `chat-5/card-views` | chat-4's G pushed | 1 to 6, 8 |
| Join | Merge A and B onto the piece branch, the checks, the pull request | `chat-5/live-cards` | A and B pushed | all, together |
| Close | Shared with pieces 4 and 6 (`chat-4-plan.md`) | `chat/close-4-6` | all three merged | 9, all on `dev` |

### Part A · Server

- **Owns:** one migration and its tests, and `docs/names.json`.
- **Gives the other parts:** `chat_card_events(event_ids uuid[])` with the row shape G's note names, and `date_poll_votes` in Realtime.
- **Notes:** use `schema-architect`, then `/rls-audit`.
  - `chat_card_events` uses `can_see_event` and the block rules for every count and face, and returns no row for an event the caller can't see.
  - Piece 1's audit found that Realtime sends deleted rows without the read policy. So hear a `date_poll_votes` delete only as "read the card again", as chat-2 did for its votes.

### Part B · The cards

- **Screens and boards:** `V2ChatCardRsvp`, `V2ChatCardPoll`, `V2ChatCardGone`, `V2ChatCardOld` and their dark twins.
- **Owns:**
  - a new `lib/features/chat_cards/` (except `host_row.dart`, which is piece 6's): the frame, both cards, their controller and repository
  - `made_card.dart` (G's slot)
  - the headcount's event card in `lib/features/headcount/headcount_event_card.dart`, which moves onto the new card
  - the poll's live changes, as a new Realtime listener beside `lib/features/poll/supabase_polls_repository.dart`
- **Leaves alone:** the event page's RSVP widgets and the poll's Find a date card. The cards call the same repository methods.
- **Notes:** the event card shows `host_row.dart`'s widget under its answers. That file stays G's stub (empty) until piece 6 fills it.

### Join

Once A and B are pushed, one thread merges them onto `chat-5/live-cards` (with G), runs the checks and opens "Chat 5 · Live cards" into `dev` as a draft. It is marked ready once chat-4 has merged.
