# Chat pieces 4 to 6 · built side by side

**Approved by Caleb on Dec 14, 2026** (11:00 PM Central, "Approve all, with Nudges changes"), with the three plans and both changes to `nudges-1` below.

Written by Claude on Dec 14, 2026 (late evening, Central), in the thread "Draw Chat boards for pieces 4 to 6". This page goes with `chat-4-plan.md`, `chat-5-plan.md` and `chat-6-plan.md`. It replaces their earlier "one part after another" order.

Caleb asked for it on Dec 14: "make all the parts just run together instead of separately … change the plans to accommodate that if needed".

## The shape

1. **One small groundwork part first (G).** It holds the shared pieces every other part would otherwise wait for: the plan reader, the agreed names for what each part gives the others, and empty "slots" in the files that more than one piece would touch. It changes nothing on screen. One thread can do it in a few hours.
2. **Then seven parts at once,** each in its own thread on its own branch, each owning its own files. The two server parts don't even wait for G.
3. **One join per piece.** When a piece's parts are pushed, one thread merges them onto the piece's branch, runs the checks and opens that piece's pull request into `dev`. Merging branches is ordinary git, so Caleb still merges only the three piece pull requests.
4. **One test for all three.** For Caleb's simulator test, a `chat-4-6/try` branch merges the three piece branches, so he tries everything together once, then asks for tweaks. It is never opened as a pull request.
5. **One close for all three,** after the last piece merges.

## Every part

| Part | What it builds | Branch | Can start | Merges into `dev` after |
| --- | --- | --- | --- | --- |
| G | Groundwork: the plan reader, the agreed names, the slots, the "From X's message" banner | `chat-4/groundwork` | the plans approved | with the first piece |
| 4A | Server: making from a message, the grey line rows | `chat-4/server` | the plans approved | PR 96 |
| 4B | Hold menu group, Add to bring list, the grey lines, Motion 45 | `chat-4/hold-menu` | G pushed | PR 96 |
| 4C | Split it, Make an event, Start a date poll, opened filled in | `chat-4/forms` | G pushed (cut from PR 96's branch) | PR 96 |
| 5A | Server: the card read, poll votes live | `chat-5/server` | the plans approved | chat-4 |
| 5B | The event card and the date poll card | `chat-5/card-views` | G pushed | chat-4 |
| 6A | The chips and Motion 44 | `chat-6/chips` | G pushed | chat-5 |
| 6B | The host's "haven't answered" row | `chat-6/host-row` | G pushed (calls nudges-1's server) | nudges-1, chat-5 |
| Join 4, 5, 6 | Merge each piece's parts onto its piece branch, run the checks, open its pull request | `chat-4/actions`, `chat-5/live-cards`, `chat-6/suggest` | that piece's parts pushed | |
| Close | One close for all three | `chat/close-4-6` | all three merged | |

## What G agrees up front

So that no part waits for another's code, G writes these down in its part note and puts them in code as stubs. A part builds against them with test fakes.

- **The server names** (built by 4A and 5A):
  - `bring_from_message(message_id, label, bring_it)` adds an item to the event's bring list, claims it and swaps out the caller's current claim when `bring_it` is set, and writes the line. All of it happens in one go.
  - `mark_made_from_message(message_id, made_kind, made_id)` writes the grey line for an event, a date poll or a cost that the phone has just made with today's `create_event`, `create_poll` or money-1's split.
  - `chat_card_events(event_ids)` is the card read.
- **The grey line's shape:** a `system` row with `data.line` set to `bring_added`, `cost_split`, `event_made` or `poll_started`, and with `data.source_id` and `data.made_id`. Ids only, no names or amounts.
- **On the phone:**
  - a `ChatLineMade` kind in `chat_line.dart`
  - the thread placing it right under its source message
  - `PlanReader` and `PlanReading`
  - a `PlanStarter` with one file per action (`start_bring.dart`, `start_split.dart`, `start_event.dart`, `start_poll.dart`), each a stub until its part fills it in
  - `made_line_text.dart` (the grey line, 4B's) and `made_card.dart` (the card, 5B's), both stubs
  - `host_row.dart` (6B's), which returns nothing until 6B fills it in
- **One owner per file.** After G, each stub file belongs to the one part named above. The strings file and `docs/names.json` are the only files several parts add to; whoever joins second keeps both sides.
- **Error codes set aside up front,** so the server parts can't clash: 4A takes RD072 to RD079 and 5A takes RD080 to RD084. `dev`, PR 96 and nudges-1 Part A all end at RD071.

## What still has to wait, and why

- **4C builds on PR 96 (money-1, open and being tested).** Split it opens money-1's Split the cost, and Make an event fills in the New event form that PR 96 changes. 4C is therefore cut from PR 96's branch and can't merge before PR 96 does. If testing changes PR 96, 4C picks up the change. Nothing else in chat-4 touches PR 96's files. Even so, the chat-4 pull request waits for PR 96, since it carries 4C.
- **6B needs nudges-1's server.** The row calls `event_waiting` and `nudge_all` from nudges-1 Part A, which is pushed on `nudges-1/who-hasnt` with no pull request yet. 6B builds against those names now and merges after nudges-1. It no longer waits for nudges-1's screens.
- **Merge order into `dev`:** PR 96, then chat-4, then chat-5, then chat-6 once nudges-1 is in. Building doesn't follow this order; only merging does. chat-5 and chat-6 open as draft pull requests while they wait.
- **Migration timestamps:** 4A and 5A each add one migration. When one merges after another merged migration that has a later timestamp, the join renames its file to come after, as chat-1's did.

## Changes to `nudges-1`, approved by Caleb on Dec 14 (11:00 PM Central)

`nudges-1-plan.md` itself is left as it was approved. Its threads build these two changes and note them in their part notes.

1. **`nudge_all` takes an optional `asks`** (`answer`, `pay`, `bring`), built in nudges-1 Part A. Calls without it ask for everything, as planned. This lets Chat's card nudge people only about answering, so 6B needs no server part of its own. If Caleb says no, the card's button nudges for everything someone is waiting on, and its words change to "Nudge all 3".
2. **nudges-1 Parts B and C run at the same time.** C's Automatic nudges row goes in a file of its own, and B leaves one empty slot for it on Who hasn't. B and C then share no files, and the group Settings switch was already separate.
