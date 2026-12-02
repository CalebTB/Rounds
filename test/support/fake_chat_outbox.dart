import 'dart:async';

import 'package:rounds/features/chat/chat_outbox.dart';

/// The waiting messages in memory, as the phone keeps them. Seed with
/// [put] or [entries]; while [hold] is set every call waits on it first,
/// and [failure] makes every call throw it.
class FakeChatOutbox implements ChatOutbox {
  FakeChatOutbox([List<ChatOutboxEntry> entries = const []])
    : entries = List.of(entries);

  /// What is kept now, in the order put.
  final List<ChatOutboxEntry> entries;

  Object? failure;
  Completer<void>? hold;

  /// Every client id removed, in order.
  final removed = <String>[];

  @override
  Future<List<ChatOutboxEntry>> all() async {
    await _check();
    return List.of(entries)..sort((a, b) => a.createdAt.compareTo(b.createdAt));
  }

  @override
  Future<void> put(ChatOutboxEntry entry) async {
    await _check();
    final at = entries.indexWhere((kept) => kept.clientId == entry.clientId);
    if (at < 0) {
      entries.add(entry);
    } else {
      entries[at] = entry;
    }
  }

  @override
  Future<void> remove(String clientId) async {
    await _check();
    removed.add(clientId);
    entries.removeWhere((kept) => kept.clientId == clientId);
  }

  Future<void> _check() async {
    await hold?.future;
    final refused = failure;
    if (refused != null) throw refused;
  }
}
