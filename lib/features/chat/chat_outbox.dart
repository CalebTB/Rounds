import 'package:flutter/foundation.dart';

/// A message typed but not yet taken by the server: it reads "Waiting to
/// send" while the phone is offline, or "Not sent. Tap to retry." once a
/// send failed (MvpChatOffline, MvpChatFailed). Kept on the phone so it
/// survives the app closing (Caleb, Dec 2).
@immutable
class ChatOutboxEntry {
  const ChatOutboxEntry({
    required this.clientId,
    required this.eventId,
    required this.authorId,
    required this.body,
    required this.createdAt,
    this.failed = false,
  });

  /// The phone's own id for the send (`IdMaker`), kept for every try, so
  /// the server posts it once however often it is sent. Also the entry's
  /// key in the outbox.
  final String clientId;

  final String eventId;

  /// Who typed it: the person signed in then. Only their own entries are
  /// sent, so "Sign in as" switching people on one phone never sends one
  /// person's message as another's.
  final String authorId;

  /// The text as typed.
  final String body;

  /// When it was typed, in UTC: the outbox's order, oldest first.
  final DateTime createdAt;

  /// Whether a send failed: "Not sent. Tap to retry." rather than waiting.
  final bool failed;

  /// The same entry, marked failed or waiting again.
  ChatOutboxEntry withFailed(bool failed) => ChatOutboxEntry(
    clientId: clientId,
    eventId: eventId,
    authorId: authorId,
    body: body,
    createdAt: createdAt,
    failed: failed,
  );

  /// The entry as JSON, for the phone's storage.
  Map<String, Object?> toJson() => {
    'client_id': clientId,
    'event_id': eventId,
    'author_id': authorId,
    'body': body,
    'created_at': createdAt.toUtc().toIso8601String(),
    'failed': failed,
  };

  /// An entry [toJson] wrote. Throws a [FormatException] or a [TypeError]
  /// for anything else.
  factory ChatOutboxEntry.fromJson(Map<String, dynamic> json) =>
      ChatOutboxEntry(
        clientId: json['client_id'] as String,
        eventId: json['event_id'] as String,
        authorId: json['author_id'] as String,
        body: json['body'] as String,
        createdAt: DateTime.parse(json['created_at'] as String).toUtc(),
        failed: json['failed'] as bool? ?? false,
      );

  @override
  bool operator ==(Object other) =>
      other is ChatOutboxEntry &&
      other.clientId == clientId &&
      other.eventId == eventId &&
      other.authorId == authorId &&
      other.body == body &&
      other.createdAt == createdAt &&
      other.failed == failed;

  @override
  int get hashCode =>
      Object.hash(clientId, eventId, authorId, body, createdAt, failed);

  @override
  String toString() =>
      'ChatOutboxEntry($clientId, $eventId${failed ? ', failed' : ''})';
}

/// The messages waiting to send, kept on the phone. Only this knows where.
/// An entry stays until the server has taken it (or it is given up), then
/// is removed by its client id.
abstract interface class ChatOutbox {
  /// Every waiting message, in every chat, oldest first.
  Future<List<ChatOutboxEntry>> all();

  /// Adds [entry], or replaces the one with its client id (to mark it
  /// failed, or waiting again).
  Future<void> put(ChatOutboxEntry entry);

  /// Removes the entry with [clientId]; nothing happens if there is none.
  Future<void> remove(String clientId);
}
