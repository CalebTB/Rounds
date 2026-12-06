import 'dart:async';

import 'package:rounds/features/chat/chat_thread_copies.dart';
import 'package:rounds/features/chat/chat_thread_copy.dart';

/// The chats' last threads in memory, as the phone keeps them, by person
/// and event. It records every [kept] write; while [hold] is set every
/// call waits on it first, and [failure] makes every call throw it.
class FakeChatThreadCopies implements ChatThreadCopies {
  /// What is kept now, by `'<person id>:<event id>'`.
  final copies = <String, ChatThreadCopy>{};

  /// Every copy written, in order.
  final kept = <({String personId, String eventId, ChatThreadCopy copy})>[];

  Object? failure;
  Completer<void>? hold;

  /// [personId]'s copy of the event's chat as kept now, or null.
  ChatThreadCopy? of(String personId, String eventId) =>
      copies['$personId:$eventId'];

  @override
  Future<ChatThreadCopy?> read({
    required String personId,
    required String eventId,
  }) async {
    await _check();
    return of(personId, eventId);
  }

  @override
  Future<void> keep({
    required String personId,
    required String eventId,
    required ChatThreadCopy copy,
  }) async {
    await _check();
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
