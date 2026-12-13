import 'dart:async';

import 'package:rounds/features/chat/chat_room.dart';
import 'package:rounds/features/chat/chat_thread_copies.dart';
import 'package:rounds/features/chat/chat_thread_copy.dart';

/// The chats' last threads in memory, as the phone keeps them, by person
/// and chat. A chat is named by its room's `ChatRoom.storageKey`: the
/// event's id for an event's chat. It records every [kept] write; while [hold] is set every
/// call waits on it first, and [failure] makes every call throw it.
class FakeChatThreadCopies implements ChatThreadCopies {
  /// What is kept now, by `'<person id>:<room's storage key>'`.
  final copies = <String, ChatThreadCopy>{};

  /// Every copy written, in order.
  final kept = <({String personId, String eventId, ChatThreadCopy copy})>[];

  Object? failure;
  Completer<void>? hold;

  /// [personId]'s copy of the chat [eventId] names as kept now, or null.
  ChatThreadCopy? of(String personId, String eventId) =>
      copies['$personId:$eventId'];

  @override
  Future<ChatThreadCopy?> read({
    required String personId,
    required ChatRoom room,
  }) async {
    await _check();
    return of(personId, room.storageKey);
  }

  @override
  Future<void> keep({
    required String personId,
    required ChatRoom room,
    required ChatThreadCopy copy,
  }) async {
    await _check();
    final eventId = room.storageKey;
    kept.add((personId: personId, eventId: eventId, copy: copy));
    copies['$personId:$eventId'] = copy;
  }

  /// Every person whose copies were cleared, in order.
  final cleared = <String>[];

  @override
  Future<void> clear(String personId) async {
    await _check();
    cleared.add(personId);
    copies.removeWhere((key, _) => key.startsWith('$personId:'));
  }

  @override
  Future<void> dropCleared(DateTime now) async {
    await _check();
    copies.removeWhere((_, copy) {
      final clearsAt = copy.clearsAt;
      return clearsAt == null || !clearsAt.isAfter(now);
    });
  }

  Future<void> _check() async {
    await hold?.future;
    final refused = failure;
    if (refused != null) throw refused;
  }
}
