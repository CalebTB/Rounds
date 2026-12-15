# Chat piece 4 · Part G · Groundwork (for pieces 4, 5 and 6)

Built Dec 15, 2026 on `chat-4/groundwork`. No pull request of its own: it merges into `dev` with chat-4 through the join (`chat-4-6-together.md`). From `docs/sprints/chat-4-plan.md`, Part G, and `docs/sprints/chat-4-6-together.md`, "What G agrees up front".

The close folds this note into `docs/sprints/chat-4.md`.

## What was built

Nothing changes on screen: every existing test and all 318 board-shot goldens pass unchanged.

- **Builds 2, the plan reader.** `lib/features/chat_plan/plan_reader.dart`: `PlanReader.read(text, now, zone)` returns a `PlanReading` (name, days, time, amount in cents, bring item, all optional). It uses plain rules, no network, no strings file and no widgets. It is split by job into `plan_amounts.dart`, `plan_times.dart`, `plan_days.dart`, `plan_bring.dart` and `plan_name.dart`, with `plan_span.dart` shared.
- **The grey line's kind.** `ChatLineMade` and `ChatMade` in `lib/features/chat/chat_line.dart`. `ChatMessage.fromRow` reads Part A's line into it, and the phone's copy keeps it.
- **The thread places it.** `chatRows` (`chat_rows.dart`) gives each line a `ChatMadeRow` right under its source message, with messages in between left below. When the source is gone, the line sits where its own time puts it. The thread view draws a `ChatMadeRow` as `MadeCard(line: MadeLineText(...))`, and the "new below" pill counts it.
- **The stub files.** Each one compiles and does nothing yet:
  - `lib/features/chat_plan/`: `start_bring.dart`, `start_split.dart`, `start_event.dart`, `start_poll.dart` (each a `PlanStart`, not `ready`, opening nothing), `made_line_text.dart` (draws nothing) and `made_card.dart` (shows its `line`)
  - `lib/features/chat_cards/host_row.dart` (shows nothing)
  - `lib/features/chat_suggest/suggest_slot.dart` (shows nothing)
- **The slots.**
  - The thread view draws `SuggestSlot` under every message of yours, with `newest` set for your newest sent one. Piece 6 Part A never has to touch the thread view.
  - `MadeCard` is piece 5's slot for the card.
  - `HostRow` is piece 6's slot on piece 5's card.
- **The "From X's message" banner.** `FromMessageBanner` in `lib/core/widgets/banner/` (V2ExpenseFromChat's banner): mint-tint with radius-md, the new `quote` icon, "From your message" or "From Dana's message" in footnote, and the words in callout-strong, all in mint-ink. It has two new strings, `fromYourMessage` and `fromTheirMessage`, and `ComponentAmounts.fromMessageIcon` (20).
- **The agreed repositories and models.**
  - `ChatPlanRepository` with `SupabaseChatPlanRepository`, `ChatPlanFailure` and `chatPlanRepositoryProvider` (`lib/features/chat_plan/`).
  - `ChatCardEvent`, `ChatCardDay`, `ChatCardState` and the `ChatCardsRepository` interface (`lib/features/chat_cards/`).
- **Fakes.** `test/support/fake_chat_plan_repository.dart` writes the line into `FakeChatRepository`, as the server does. `test/support/fake_chat_cards_repository.dart` covers the card read. `FakeChatRepository` gains `messageWith(id)`.

## What was left out, and why

- **The words of the new lines.** `chat_line_words.dart` reads `ChatLineMade` as "Update Rounds to see this" until Part B words it. No such line exists before Part A's server is joined, so no one sees the stand-in.
- **The Supabase side of `ChatCardsRepository`.** It belongs to piece 5 Part B, with the cards' controller and live changes (chat-5 plan, Part B "Owns").
- **The "Design:" commit** that copies the piece 4 to 6 boards into `design/`. No part was given it. Each screen part, or the join, makes it for its own boards; see "For the other parts".

## Schema changes

None. Part A (`chat-4/server`, migration `20261215051500_chat_made_from_message.sql`) and piece 5 Part A (`chat-5/server`) build to the names below.

## Decisions made along the way

- **G1** (default, waiting on Caleb): **the line keeps `actor_id` and `actor_name`.** It carries them as every grey line does (`headcount_event` does), so a phone can say "Dana split …". "Ids only" holds for what was made: no title, label or amount. Part A built it this way.
- **G2** (default): **made kinds map one to one.** `made_kind` is `cost`, `event` or `poll`. For a date poll, `made_id` is the event's id, since `create_poll` makes an event. A bring item's line is written by `bring_from_message` itself, so `ChatMade.bring` has no `made_kind`.
- **G3** (default): **error codes.** RD072 `message_not_found`, RD073 `not_a_message`, RD074 `no_event_here`, RD075 `not_your_message`, RD076 `made_not_found`, RD077 `already_marked`, and RD080 `too_many_ids` for the card read. RD078, RD079 and RD081 to RD084 are free.
- **G4** (default): **`chat_card_events` gains `host_id`.** Piece 6's row shows to the host alone, so the card needs to know who that is.
- **G5** (default): **the reader doesn't cut a name to length.** The plan says the name is cut to the name's length limit. That limit comes from the server (`LimitsRepository`), so the form that takes the name cuts it with its own `maxLength`, as it does for typing.
- **G6** (default): **reader rules the plan left open.**
  - Days come back earliest first, each once.
  - "next Friday" is the same as "Friday": the next one to come.
  - Lower-case "sat", "sun" and "wed" aren't days, because they're words.
  - "Grab", "get" and "pick up" read as bringing only after someone who'd do it ("I'll grab", "can someone get"), so "Let's grab dinner Friday" brings nothing.
  - A bring item drops a leading "the", "some", "a" or "an", and gets a capital ("Chips").
  - A message that only brings something has no name.
  - With an amount, "I paid", "Spent" or "Grabbed" leave the name ("Grabbed ice and drinks, $40" gives "Ice and drinks").
- **G7** (default): **the reader lives on the phone's own types.** It uses the app's `CalendarDay`, `ClockTime` and `PhoneTimeZone`, which import only `flutter/foundation.dart` for `@immutable`. It has no widgets and no network.
- **G8** (default): **every message of yours carries the chips' slot.** The thread puts `SuggestSlot` under each of your messages, sent or waiting, not only the newest. That way a message keeps its place in the widget tree as it sends and as a newer one arrives, and its Motion 21 isn't cut short.
- **G9** (default): **the New line can sit above a made line.** When a made line is the first unread, the New line goes right above it, under its source message.

## Names added or changed

No tables or server functions are added here; Parts 4A and 5A add theirs to `docs/names.json`. The new Dart names, and the server names they call, are the contract below.

## For the other parts

Every name in `chat-4-6-together.md`'s "What G agrees up front", as built. Each part builds against these with the fakes until the server part is joined.

### The server (4A and 5A, both confirmed building to it)

- **`bring_from_message(message_id uuid, label text, bring_it boolean default false) returns uuid`**
  - It returns the new bring item's id.
  - It adds the item as `add_slot` does. With `bring_it`, it claims the item and gives up the caller's current claim on that event. Then it writes the `bring_added` line, all in one go.
  - Errors, in Part A's order: RD001, RD072, RD073, RD074, RD015, RD039, 23514, RD044 (and RD047). Signed out gets 42501.
- **`mark_made_from_message(message_id uuid, made_kind text, made_id uuid) returns uuid`**
  - It returns the line's message id.
  - `made_kind` is `cost`, `event` or `poll`.
  - Errors, in Part A's order: RD001, 22023 (a null or unknown kind), RD072, RD073, RD015, then for a cost RD074 and RD075, then RD076, then for an event or poll RD074, then RD077.
  - A cost on another event than the chat's, or a null `made_id`, is RD076.
  - **On RD077 the caller treats the call as done** (Part A's note), as the outbox does for a retried send.
- **The line:** a `system` row in `event_messages` or `group_messages`, with `data {line, actor_id, actor_name, source_id, made_id}`.
  - `line` is `bring_added`, `cost_split`, `event_made` or `poll_started`.
  - `made_id` is the bring item's id, the expense's id, or the event's id (for an event or a date poll).
- **`chat_card_events(event_ids uuid[]) returns table`**, one row per event the caller can see, in the order asked, each once. A null or empty array returns no rows.
  - **Columns:** `event_id`, `title`, `state` (`open`, `polling` or `cancelled`), `starts_at`, `starts_on` (both null while polling), `place_name`, `address`, `going`, `maybe`, `no`, `going_faces`, `maybe_faces`, `no_faces` (up to 5 ids each, newest first, never null), `my_answer` (`going`, `maybe`, `no` or null), `answered`, `asked`, `days`, `host_id`.
  - **`days`** is null unless polling (an empty array for a poll with no days). Otherwise it is earliest first, each `{option_id, starts_at, starts_on, can, mine}`.
  - **Who's counted:** counts, faces, `answered` and `asked` use the event's audience, less the people the caller blocked. Web guests aren't counted.
  - **Errors:** RD001, and RD080 for more than 50 ids.
  - **Live changes:** `date_poll_votes` joins Realtime with its own key and no `event_id`. A listener filters by `option_id=in.(…)` and hears a delete only as "read the card again".

### On the phone

| Name | File | Owner after G |
| --- | --- | --- |
| `PlanReader.read(text, now, zone)` → `PlanReading` | `lib/features/chat_plan/plan_reader.dart` (+ `plan_*.dart`) | G (others call it as it is) |
| `PlanAction` (bring, split, event, poll) | `plan_action.dart` | G |
| `PlanSource` (messageId, room, authorId, text, authorName; `.of(message, viewerId:, authorName:)`) | `plan_source.dart` | G |
| `PlanStart` (`ready`, `start(context, source, reading)` → `Future<bool>` made) | `plan_start.dart` | G |
| `PlanStarter.start(context, action, source, reading)`, `PlanStarter.ready(action)` | `plan_starter.dart` | G |
| `StartBring` | `start_bring.dart` | 4B |
| `StartSplit`, `StartEvent`, `StartPoll` | `start_split.dart`, `start_event.dart`, `start_poll.dart` | 4C |
| `ChatPlanRepository`, `SupabaseChatPlanRepository`, `ChatPlanFailure`, `chatPlanRepositoryProvider` | `chat_plan_repository.dart`, `supabase_chat_plan_repository.dart`, `chat_plan_failure.dart`, `chat_plan_providers.dart` | G (4B and 4C call them) |
| `ChatLineMade`, `ChatMade` | `lib/features/chat/chat_line.dart` | G |
| `ChatMadeRow`, its place under the source | `lib/features/chat/chat_rows.dart` | G |
| The `ChatLineMade` case in `chatLineText` | `lib/features/chat/chat_line_words.dart` | 4B |
| `MadeLineText(row:, viewerId:)` | `lib/features/chat_plan/made_line_text.dart` | 4B |
| `MadeCard(row:, viewerId:, line:)` | `lib/features/chat_plan/made_card.dart` | 5B |
| `ChatCardEvent`, `ChatCardDay`, `ChatCardState`, `ChatCardsRepository` | `lib/features/chat_cards/chat_card_event.dart`, `chat_cards_repository.dart` | 5B |
| `HostRow(event:, viewerId:)` | `lib/features/chat_cards/host_row.dart` | 6B |
| `SuggestSlot(row:, newest:)` | `lib/features/chat_suggest/suggest_slot.dart` | 6A |
| `FromMessageBanner(text:, authorName:)` | `lib/core/widgets/banner/from_message_banner.dart` | G (4B and 4C put it on their forms) |
| `FakeChatPlanRepository`, `FakeChatCardsRepository` | `test/support/` | G; a part may add to them |

Notes for each part:

- **4B and 4C.** A starter opens its form and returns true once something was made. That's after `bring_from_message`, or after making the thing and then `mark_made_from_message`. Backing out returns false and writes nothing. Set `ready` to true once the form is built: the hold menu and the chips offer only ready actions. The banner goes at the top of each form, with `AppSpacing.space2` above it as on the boards.
- **4B.** `chatLineText`'s `ChatLineMade` case is yours to word. It is also the event page's Chat card line when it is the last message. Motion 45's glow on the source message can reuse Motion 41's glow (`chat_jump_glow.dart`). If it needs a hook in `chat_thread_view.dart`, say so in your note, since G's slots are the only other edits there.
- **5B.** `MadeCard` decides card or line. It sees the `ChatMadeRow` (`row.line.made`, `row.line.madeId`) and the room (`row.message.room`). Show `HostRow(event:, viewerId:)` under the event card's answers.
- **6A.** `SuggestSlot` gets every own row, with `newest` true only for your newest sent message. Read it with `PlanReader` and offer only actions where `PlanStarter.ready` is true.
- **6B.** `HostRow` gets the card's `ChatCardEvent`, with `hostId`, `start` and `faces`.
- **Boards.** No part was handed the "Design:" commit that copies the piece 4 to 6 boards into `design/` and `design/INDEX.md`. Approving the plans said yes to it. Unless the coordinator says otherwise, each screen part (4B, 4C, 5B, 6A, 6B) copies its own boards and Motion into `design/` in its branch, under its piece's heading, and the joins keep both sides of `design/INDEX.md`.
- **Strings.** The strings file and `docs/names.json` are shared. After `flutter gen-l10n`, Flutter 3.50 rewrites the generated header: put back the `flutter_localizations` import and the three delegates by hand.

## Known bugs and rough edges

- The reader reads English only, and the US month-first order for "12/20". Its mistakes are fixed in the form; nothing is made without a tap.
- "Friday's game" keeps "'s game" in the name once "Friday" goes, and the start trim takes it off. "Friday night dinner" reads as "Night dinner".

## Done-when checks

- **Done when 6:** passed. `test/features/chat_plan/plan_reader_test.dart` covers 55 example messages: days by name and date, "tonight" and "tomorrow", times with and without AM/PM, amounts with and without cents, "I'll bring", "I can bring" and "bringing", and messages with nothing to find. It also checks the phone's zone and that one day versus several marks an event versus a date poll.
- **The stubs compile, and every existing test and golden passes unchanged:** passed. `flutter analyze` is clean, the chat and core tests pass, and `test/board_shots/board_shots_test.dart` passes 318 of 318.
- **The seams:** `test/features/chat_plan/chat_plan_seams_test.dart` covers the line's shape, its place under its source, the starters not being ready, the fakes and the card row. `test/core/widgets/from_message_banner_test.dart` covers the banner.

## Phone steps

None. Nothing changes on screen.

## Checks

On this branch, with Flutter 3.50.3 (CI's):

- `python3 scripts/check_all.py`: clean (names, refs, 1780 Dart files, release guards, push words, 159 built boards).
- `flutter analyze`: no issues.
- `flutter test test/features/chat_plan test/core/widgets/from_message_banner_test.dart`: all passed.
- `flutter test test/features/chat`: 284 passed.
- `flutter test test/core`: 1125 passed.
- `flutter test test/board_shots/board_shots_test.dart`: 318 passed, no golden changed.
- The full suite runs on GitHub CI.
