import 'package:flutter/foundation.dart';

import 'chat_message.dart';
import 'chat_thread.dart';

/// The last thread a chat read from the server, kept on the phone, so a
/// chat opened with no connection still shows its messages and a working
/// box (Sprint 9's phone finding 5). Only the most recent [keptMessages]
/// are kept, with which of them the person reported, and whether they
/// muted the chat. The New line isn't kept: offline, the chat can't be
/// marked read, so it shows none (decision 18).
///
/// It knows when the server clears the chat ([clearsAt]), so the app drops
/// it at start-up once that has passed (`ChatThreadCopies.dropCleared`).
@immutable
class ChatThreadCopy {
  const ChatThreadCopy({
    required this.messages,
    required this.reported,
    required this.muted,
    this.clearsAt,
  });

  /// The copy of [thread]: its newest [keptMessages] messages, and the
  /// reports among them, with when the server clears it, if known.
  factory ChatThreadCopy.of(ChatThread thread, {DateTime? clearsAt}) {
    final all = thread.messages;
    final kept = all.length > keptMessages
        ? all.sublist(all.length - keptMessages)
        : all;
    final ids = {for (final message in kept) message.id};
    return ChatThreadCopy(
      messages: List.unmodifiable(kept),
      reported: {...thread.reported.where(ids.contains)},
      muted: thread.muted,
      clearsAt: clearsAt?.toUtc(),
    );
  }

  /// A copy [toJson] wrote. Throws a [FormatException] or a [TypeError]
  /// for anything else.
  factory ChatThreadCopy.fromJson(Map<String, dynamic> json) => ChatThreadCopy(
    messages: [
      for (final row in json['messages'] as List<dynamic>)
        ChatMessage.fromRow(row as Map<String, dynamic>),
    ],
    reported: {
      for (final id in json['reported'] as List<dynamic>) id as String,
    },
    muted: json['muted'] as bool,
    clearsAt: switch (json['clears_at']) {
      final String at => DateTime.parse(at).toUtc(),
      _ => null,
    },
  );

  /// The most messages kept for one chat: a long evening's worth, and
  /// little enough to write after every read.
  static const keptMessages = 200;

  /// Oldest first, as the server returned them.
  final List<ChatMessage> messages;
  final Set<String> reported;
  final bool muted;

  /// When the server clears this chat (`ChatClearing.momentOf`), in UTC,
  /// or null when it wasn't known as the copy was written, or the copy was
  /// written before copies knew it.
  final DateTime? clearsAt;

  /// The thread to show from it, with no New line.
  ChatThread get thread =>
      ChatThread(messages: messages, reported: reported, muted: muted);

  /// The copy as JSON, for the phone's storage.
  Map<String, Object?> toJson() => {
    'messages': [for (final message in messages) message.toRow()],
    'reported': [...reported],
    'muted': muted,
    'clears_at': clearsAt?.toIso8601String(),
  };
}
