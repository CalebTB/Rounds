# Chat piece 2 · Part B · One chat screen for both rooms

Built Dec 13, 2026 for `chat-2/crew`, from `docs/sprints/chat-2-plan.md`, Part B. The whole piece goes on one branch and one pull request into `dev` (Decided), so this part has no pull request of its own.

The close folds this note into `docs/sprints/chat-2.md`.

## What was built

Builds line 20, and line 21 on the phone for event chats. A pure refactor: nothing on screen changed, no strings were added, and no golden moved.

- **`ChatRoom`** (`lib/features/chat/chat_room.dart`): a sealed, immutable room, `ChatRoom.event(eventId)` (`EventChatRoom`) or `ChatRoom.group(groupId)` (`GroupChatRoom`), equal by kind and id.
- Everything in `lib/features/chat/` that took an event id now takes a room: `ChatScreen`, `ChatBody`, the thread controller, the outbox and its controller, the phone's copies, the live changes, the providers, the chat's people, the summary, the quote, reacting, Who reacted, the hold menu's Delete and Report, and the `ChatRepository` interface.
- **`ChatMessage.room`** replaces `ChatMessage.eventId`. A row names its room by `event_id` or `group_id`; the phone's copy writes it the same way.
- **`ChatOutboxEntry.room`** replaces `ChatOutboxEntry.eventId`, kept as `event_id` or `group_id`.
- **`SupabaseChatRepository`** makes exactly today's calls for an event room. Each method's group branch is `_crewChat`, which throws `UnimplementedError` until Part C.
- The chat route (`_chatPage` in `lib/core/navigation/app_tabs.dart`) opens `ChatScreen(room: ChatRoom.event(id))`.

No boards were built from: no screen changed.

## What was left out, and why

- The crew chat's server calls, its people for @, its copy's clearing moment, its top bar, its notice, its back and the push banner's chat on screen. Part C builds the crew chat. Each has a marked group branch (see "For the other parts").

## Schema changes

None.

## Decisions made along the way

- **B1.** `ChatRoom` is sealed with two final subclasses, so a `switch` on a room must name both, and every group branch is easy to find. Default, waiting on Caleb.
- **B2.** An event room's storage key is the event's id alone, so `chat_copy:<person>:<event>` is unchanged and copies kept by the current build still read. A group room's is `group:<group id>`, so its copy is `chat_copy:<person>:group:<group>`. Ids are UUIDs, so the two never collide, and Settings' sign-out `clear(personId)` still clears both. Default, waiting on Caleb.
- **B3.** Rows and kept entries name the room by `event_id` or `group_id` (`ChatRoom.toRow`/`ChatRoom.fromRow`). This matches `group_messages.group_id` in the spec, and a waiting message or copy saved by the current build (with `event_id`) reads back as an event room and still sends. A row naming neither is a `FormatException`, so the outbox and copies drop it as they drop anything else they can't read. Default, waiting on Caleb.
- **B4.** Every repository method but `reportedMessageIds` takes the room, including the ones that act on one message (`message`, `react`, `takeBack`, `whoReacted`, `delete`, `report`). The crew chat has its own functions for these (`react_to_group_message`, `delete_group_message` and the rest), so the repository has to know which chat the message is in. `reportedMessageIds` stays roomless: `reports.message_id` covers both chats. Default, waiting on Caleb.
- **B5.** `chatOriginalProvider` (a quote's original, read by id) is keyed by `({ChatRoom room, String messageId})`, and `ChatReplyOf` carries `room` in place of `eventId`. Default, waiting on Caleb.
- **B6.** `ChatBody` reads its event only for an event room (`room.eventId`). A group room has no event detail, no chat-on-screen holder and no event to go back to yet, and the thread shows once it and the crew have loaded. That is a seam, not a design: Part C gives a crew chat its own top bar, notice and back. Default, waiting on Caleb.

## Names added or changed

None in `docs/names.json`: no table or server function. The Dart names are new or renamed only inside the chat feature (`ChatRoom`, `EventChatRoom`, `GroupChatRoom`; `eventId` became `room` on `ChatMessage`, `ChatOutboxEntry`, `ChatScreen`, `ChatBody`, `ChatHeldMessage`, `ChatReacting`, `ChatThreadController`).

## For the other parts

**Files touched outside `lib/features/chat/` and the chat route:** `lib/features/event/event_chat_card.dart`, `event_screen.dart` and `live_chat_card.dart`. These are one-line call-site changes to `chatSummaryProvider(ChatRoom.event(eventId))` and `changes(ChatRoom.event(eventId))`, because the summary provider is now keyed by room. `liveChatCardProvider` is still keyed by the event's id. In tests: the two fakes in `test/support/`, and the tests that built a `ChatMessage`, `ChatOutboxEntry` or copy with an event id.

**`ChatRoom`** (`lib/features/chat/chat_room.dart`, also exported by `chat_message.dart`):

```dart
const ChatRoom.event(String eventId)   // EventChatRoom
const ChatRoom.group(String groupId)   // GroupChatRoom
factory ChatRoom.fromRow(Map<String, dynamic> row) // event_id or group_id
String? get eventId;    // null for a group room
String? get groupId;    // null for an event room
String get storageKey;  // 'e1' or 'group:g1'
Map<String, String> toRow(); // {'event_id': …} or {'group_id': …}
```

**`ChatRepository`:**

```dart
Future<List<ChatMessage>> messages(ChatRoom room, {ChatMessage? before, int limit});
Future<ChatMessage?> message(ChatRoom room, String messageId);
Future<Set<String>> reportedMessageIds();
Future<ChatMessage> send({required ChatRoom room, required String clientId, required String body, String? replyToId, List<String> mentions});
Future<void> react(ChatRoom room, String messageId, ChatReaction reaction);
Future<void> takeBack(ChatRoom room, String messageId);
Future<List<ChatReactionBy>> whoReacted(ChatRoom room, String messageId);
Future<void> delete(ChatRoom room, String messageId);
Future<void> report(ChatRoom room, String messageId);
Future<bool> setMuted(ChatRoom room, {required bool muted});
Future<DateTime?> markRead(ChatRoom room);
Future<ChatSummary> summary(ChatRoom room);
Stream<void> changes(ChatRoom room);
Stream<ChatReactionChange> reactionChanges(ChatRoom room);
```

`ChatSummary.fromRow(row, room: room)` and `ChatMessage.fromRow(row)` read a `group_id` row as a group room.

**Providers, keyed by `ChatRoom`:** `chatThreadProvider(room)`, `liveChatProvider(room)`, `chatSummaryProvider(room)`, `chatPeopleProvider(room)`, and `chatOriginalProvider((room: room, messageId: id))`. `chatOutboxControllerProvider` is app-wide: `write(room, body, …)`, and `ChatOutboxState.inChat(room, authorId)`.

**Where Part C plugs in the crew chat:**

1. `SupabaseChatRepository` (`lib/features/chat/supabase_chat_repository.dart`): every method switches on the room. Its `GroupChatRoom() => _crewChat(room)` branches are where the crew chat's calls go: `group_messages` and `group_message_reactions` reads, and `send_group_message`, `delete_group_message`, `report_group_message`, `react_to_group_message`, `take_back_group_reaction`, `set_group_chat_muted`, `mark_group_chat_read` and `group_chat_summary`. Live changes need a `SupabaseChatChanges` listener on `group_messages` and `group_message_reactions` filtered by `group_id`, beside `forEvent` and `reactionsFor`. When every branch is filled, remove `_crewChat`.
2. `chatPeopleProvider` (`chat_people.dart`): the `GroupChatRoom() => const []` branch becomes the group's active members.
3. `ChatThreadController._clearsAt` (`chat_thread_controller.dart`): a group room returns null today. `SharedPreferencesChatThreadCopies.dropCleared` drops every copy with no clearing moment at start-up, so a crew chat's copy lasts only until the app restarts until this branch says when it clears.
4. `ChatBody` (`chat_body.dart`): its event-only parts read `room.eventId`: the event detail, `_onScreen` (the push banner's `showingChatProvider`, which is still keyed by event id in `lib/core/pushes/chat_on_screen.dart`), `_readEventAgain` and `_back`. A crew chat's top bar title, notice, empty state, way back and chat on screen go here.
5. The crew chat's route: `ChatScreen(room: ChatRoom.group(groupId))`.

`FakeChatRepository` and `FakeChatThreadCopies` (`test/support/`) keep and record each chat by `room.storageKey`, so a test still names an event's chat by its id. `FakeChatRepository.roomOf(key)` turns a key back into a room: `'group:g1'` is a crew chat.

## Known bugs and rough edges

- A group room's calls throw `UnimplementedError` until Part C. Nothing opens one yet.

## Done-when checks

- **Line 20 (Builds), event chats unchanged:** passed. `flutter test test/features/chat` and the chat and event goldens pass. The only test edits pass a room where an event id was.
- **Line 7, event chats still open, send and receive:** passed for this build's side. `test/features/chat/chat_room_test.dart` reads back a copy and a waiting message saved in the current build's format, and sends the waiting message to its event. The 1.5 phone's side, and polls in event chats, belong to Parts A and E.
- **New tests** (`chat_room_test.dart`, 10): room equality and hash, event and group ids, storage keys, rows both ways, the copy key unchanged for events, an old copy reading back, a crew copy kept apart, an old outbox entry reading back and sending, and a crew outbox entry round-tripping.

## Phone steps

None new: nothing on screen changed. Part C's crew chat steps cover the group room.

## Checks

- `python3 scripts/check_all.py`: clean.
- `flutter analyze`: no issues.
- `flutter test test/features/chat`: 259 passed.
- `flutter test test/board_shots/board_shots_test.dart --name "Chat|Event"`: 62 passed. No golden changed.
- `flutter test test/core/navigation/chat_route_test.dart test/features/event test/features/inbox/inbox_chat_test.dart test/features/settings/settings_account_test.dart test/features/settings/settings_stores_test.dart`: 443 passed.
- Not run locally: `test/local_stack/event_chat_local_stack_test.dart` (needs the local stack; it compiles and analyzes clean) and the full suite, which runs on GitHub.
