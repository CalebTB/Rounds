import 'dart:async';

import 'package:rounds/core/auth/stand_in/test_people.dart';
import 'package:rounds/features/chat/chat_message.dart';
import 'package:rounds/features/chat/chat_pages.dart';
import 'package:rounds/features/chat/chat_repository.dart';
import 'package:rounds/features/chat/chat_summary.dart';

import 'fake_clock.dart';

/// Events' chats in memory, as the server keeps them, for the signed-in
/// person, [callerId]: who [caller] says, or [callerId] as given, or Sam.
/// Sends are stamped with [now] (the test's day unless set).
///
/// Seed with [addText], [addLine], [reported], [readAt] and [muted]; a
/// summary is worked out from them as `chat_summary` does, unless one is
/// put in [summaries]. Each call has its own failure to set
/// ([messagesFailure], [sendFailure], …), and while [hold] is set every
/// call waits on it first.
///
/// It records [sends], [deletes], [reports], [mutes] and [reads]. A send
/// with a client id already used returns the message it made, as
/// `send_message` does, and posts nothing.
///
/// [changes] is heard only when the test, or a write, announces it:
/// [announce] for a message in one event, [announceDelete] for a delete,
/// which reaches every listener, as Realtime's unfiltered deletes do.
/// [listening] says which events are heard now. With [signalsOnJoin] each
/// listener also hears one change as it joins, as the real channel does
/// (`SupabaseChatChanges`).
///
/// [markReadHold] and [messagesHold] hold just [markRead] or just
/// [messages], so a test can land them in either order.
///
/// Reactions (chat piece 1): seed with [addReaction]; [messages] gives
/// each page its reactions in one read ([reactionReads] counts them), and
/// [react] and [takeBack] record in [reacts] and are heard on
/// [reactionChanges], as are [announceReaction]'s. A give or swap is heard
/// by its event's listeners only, a take-back by every listener, as
/// Realtime's unfiltered deletes are. [hidden] are messages [message]
/// won't give by id, as a blocked sender's.
///
/// With [reachable] set, the server answers only while it says so: every
/// call fails as a dropped connection does (`ChatFailure(offline)`), and
/// [changes] hears nothing, as on a phone with no connection. Unset, the
/// server always answers, whatever the phone's connection says.
class FakeChatRepository implements ChatRepository {
  FakeChatRepository({
    String? callerId,
    String? Function()? caller,
    DateTime Function()? now,
  }) : _caller = caller ?? (() => callerId),
       _now = now ?? (() => testToday.toUtc());

  final String? Function() _caller;
  final DateTime Function() _now;

  /// Who is signed in now.
  String get callerId => _caller() ?? testPeople.first.id;

  /// Every event's messages, oldest first.
  final _messages = <String, List<ChatMessage>>{};

  /// The caller's reported messages, by id.
  final reported = <String>{};

  /// When the caller last read each event's chat.
  final readAt = <String, DateTime>{};

  /// The events whose chat the caller muted.
  final muted = <String>{};

  /// A summary to give for an event, in place of the one worked out.
  final summaries = <String, ChatSummary>{};

  /// Each message's reactions, by its id, each person's oldest first.
  final _reactions = <String, ChatReactions>{};

  /// Messages [message] won't give: a blocked sender's.
  final hidden = <String>{};

  ChatFailure? messagesFailure;
  ChatFailure? reportedFailure;
  ChatFailure? sendFailure;
  ChatFailure? deleteFailure;
  ChatFailure? reportFailure;
  ChatFailure? muteFailure;
  ChatFailure? readFailure;
  ChatFailure? summaryFailure;
  ChatFailure? messageFailure;
  ChatFailure? reactFailure;
  ChatFailure? whoReactedFailure;

  /// While set, [react] and [takeBack] wait on it, after recording.
  Completer<void>? reactHold;
  Completer<void>? hold;
  Completer<void>? markReadHold;
  Completer<void>? messagesHold;

  /// Whether [changes] fires once as each listener joins, as Realtime's
  /// channel does when it subscribes, the first time and after a lost
  /// connection.
  bool signalsOnJoin = false;

  /// Whether the phone calling can reach the server now; null for always.
  bool Function()? reachable;

  bool get _reachable => reachable?.call() ?? true;

  final sends =
      <
        ({
          String eventId,
          String clientId,
          String body,
          String? replyToId,
          List<String> mentions,
        })
      >[];

  /// Each [react] and [takeBack], in order: the message, and the reaction
  /// given (null for a take-back).
  final reacts = <({String messageId, ChatReaction? reaction})>[];

  /// Each message read by its id with [message].
  final messageLookups = <String>[];

  /// How many times a page's reactions were read: once a page.
  int reactionReads = 0;
  final deletes = <String>[];

  /// The ids of messages deleted with [delete]: a reply to one is refused
  /// as the server does (RD062).
  final deleted = <String>{};
  final reports = <String>[];
  final mutes = <({String eventId, bool muted})>[];
  final reads = <String>[];
  int messageReads = 0;
  int summaryReads = 0;

  /// An event's id for each listener of [changes] now.
  final listening = <String>[];

  final _announced = StreamController<String?>.broadcast();
  final _reactionsAnnounced =
      StreamController<
        ({String? eventId, ChatReactionChange change})
      >.broadcast();
  var _made = 0;

  /// The event's messages as stored now, oldest first.
  List<ChatMessage> messagesIn(String eventId) =>
      List.unmodifiable(_messages[eventId] ?? const <ChatMessage>[]);

  /// Puts [authorId]'s text message in the event's chat, as if sent at
  /// [sentAt] (now unless set). Returns it.
  ChatMessage addText(
    String eventId, {
    required String authorId,
    required String body,
    DateTime? sentAt,
    String? id,
    String? clientId,
    String? replyToId,
    List<String> mentions = const [],
  }) => _put(
    ChatMessage(
      id: id ?? _nextId(),
      room: roomOf(eventId),
      authorId: authorId,
      kind: ChatMessageKind.text,
      body: body,
      clientId: clientId ?? 'client-${_made + 1}',
      sentAt: (sentAt ?? _now()).toUtc(),
      replyToId: replyToId,
      quotedId: replyToId,
      mentions: mentions,
    ),
  );

  /// The message with [id] as stored, in any chat, or null: what a fake
  /// server function reads a message by (Chat piece 4's
  /// `FakeChatPlanRepository`).
  ChatMessage? messageWith(String id) => _find(id);

  /// Puts [message] in its event's chat as it is: one of a kind this build
  /// doesn't know, say. Returns it.
  ChatMessage addMessage(ChatMessage message) => _put(message);

  /// Puts a grey line in the event's chat, as the server writes one for a
  /// plan change. Returns it.
  ChatMessage addLine(
    String eventId,
    ChatLine line, {
    DateTime? sentAt,
    String? id,
  }) => _put(
    ChatMessage(
      id: id ?? _nextId(),
      room: roomOf(eventId),
      kind: ChatMessageKind.system,
      body: '',
      clientId: 'line-${_made + 1}',
      sentAt: (sentAt ?? _now()).toUtc(),
      line: line,
    ),
  );

  /// Deletes every message in the event's chat, as `clear_old_chats` does
  /// 7 days after it, and fires [changes] as Realtime does for a delete.
  void clear(String eventId) {
    _messages.remove(eventId);
    announceDelete();
  }

  /// Fires [changes] for the event, as Realtime does for an insert.
  void announce(String eventId) => _announced.add(eventId);

  /// Fires [changes] for every listener, as Realtime does for a delete.
  void announceDelete() => _announced.add(null);

  /// Whoever wrote [messageId] deletes it from their own phone, heard live
  /// as any delete is.
  void deletedByWriter(String messageId) {
    final message = _find(messageId)!;
    _messages[message.room.storageKey]!.remove(message);
    announceDelete();
  }

  /// Stores [personId]'s [reaction] on the message (null takes it back),
  /// heard by nobody. A swap keeps its place.
  void addReaction(String messageId, String personId, ChatReaction? reaction) {
    final now = (_reactions[messageId] ?? ChatReactions.none).withReaction(
      personId,
      reaction,
    );
    if (now.isEmpty) {
      _reactions.remove(messageId);
    } else {
      _reactions[messageId] = now;
    }
  }

  /// The message's reactions as stored now.
  ChatReactions reactionsOn(String messageId) =>
      _reactions[messageId] ?? ChatReactions.none;

  /// Stores [change] and fires [reactionChanges] with it: a give or swap
  /// for the message's event's listeners, a take-back for every listener.
  void announceReaction(ChatReactionChange change) {
    addReaction(change.messageId, change.userId, change.reaction);
    _reactionsAnnounced.add((
      eventId: change.reaction == null
          ? null
          : _find(change.messageId)?.room.storageKey,
      change: change,
    ));
  }

  /// Each page asked for, in order: the message it reads before (null for
  /// the newest), and how many.
  final pages = <({ChatMessage? before, int limit})>[];

  /// The newest [limit] stored before [before], by moment and then id, as
  /// the server's keyset reads them.
  @override
  Future<List<ChatMessage>> messages(
    ChatRoom room, {
    ChatMessage? before,
    int limit = chatPageSize,
  }) async {
    final eventId = room.storageKey;
    messageReads++;
    pages.add((before: before, limit: limit));
    await messagesHold?.future;
    await _check(messagesFailure);
    final all = [
      for (final message in messagesIn(eventId))
        if (before == null || compareChatOrder(message, before) < 0) message,
    ];
    final page = all.length > limit ? all.sublist(all.length - limit) : all;
    if (page.isNotEmpty) reactionReads++;
    return List.unmodifiable([
      for (final message in page)
        message.withReactions(reactionsOn(message.id)),
    ]);
  }

  /// Each stretch asked for with [messagesFrom], in order: the message it
  /// reads from, and how many.
  final pagesFrom = <({ChatMessage from, int limit})>[];

  /// The oldest [limit] stored at or after [from], by moment and then id.
  @override
  Future<List<ChatMessage>> messagesFrom(
    ChatRoom room,
    ChatMessage from, {
    int limit = chatPageSize,
  }) async {
    messageReads++;
    pagesFrom.add((from: from, limit: limit));
    await messagesHold?.future;
    await _check(messagesFailure);
    final all = [
      for (final message in messagesIn(room.storageKey))
        if (compareChatOrder(message, from) >= 0) message,
    ];
    final page = all.length > limit ? all.sublist(0, limit) : all;
    if (page.isNotEmpty) reactionReads++;
    return List.unmodifiable([
      for (final message in page)
        message.withReactions(reactionsOn(message.id)),
    ]);
  }

  @override
  Future<ChatMessage?> message(ChatRoom room, String messageId) async {
    messageLookups.add(messageId);
    await _check(messageFailure);
    if (hidden.contains(messageId)) return null;
    return _find(messageId);
  }

  @override
  Future<void> react(ChatRoom room, String messageId, ChatReaction reaction) =>
      _setReaction(messageId, reaction);

  @override
  Future<void> takeBack(ChatRoom room, String messageId) =>
      _setReaction(messageId, null);

  Future<void> _setReaction(String messageId, ChatReaction? reaction) async {
    reacts.add((messageId: messageId, reaction: reaction));
    await reactHold?.future;
    await _check(reactFailure);
    final message = _find(messageId);
    if (message == null) {
      if (reaction == null) return;
      throw const ChatFailure(ChatFailureKind.notFound);
    }
    if (message.kind != ChatMessageKind.text) {
      throw const ChatFailure(ChatFailureKind.refused);
    }
    if (reactionsOn(messageId).of(callerId) == reaction) return;
    announceReaction(
      ChatReactionChange(
        messageId: messageId,
        userId: callerId,
        reaction: reaction,
      ),
    );
  }

  @override
  Future<List<ChatReactionBy>> whoReacted(
    ChatRoom room,
    String messageId,
  ) async {
    await _check(whoReactedFailure);
    return [
      for (final MapEntry(:key, :value) in reactionsOn(
        messageId,
      ).byPerson.entries)
        (userId: key, reaction: value),
    ];
  }

  @override
  Future<Set<String>> reportedMessageIds() async {
    await _check(reportedFailure);
    return {
      for (final id in reported)
        if (_find(id) != null) id,
    };
  }

  @override
  Future<ChatMessage> send({
    required ChatRoom room,
    required String clientId,
    required String body,
    String? replyToId,
    List<String> mentions = const [],
  }) async {
    final eventId = room.storageKey;
    sends.add((
      eventId: eventId,
      clientId: clientId,
      body: body,
      replyToId: replyToId,
      mentions: mentions,
    ));
    await _check(sendFailure);
    // As the server does, a reply to a deleted message is refused (RD062),
    // unless it is a repeat of one already taken.
    final repeat = _messages.values.any(
      (messages) => messages.any(
        (sent) => sent.authorId == callerId && sent.clientId == clientId,
      ),
    );
    if (!repeat && replyToId != null && deleted.contains(replyToId)) {
      throw const ChatFailure(ChatFailureKind.replyGone);
    }
    for (final messages in _messages.values) {
      for (final sent in messages) {
        if (sent.authorId != callerId || sent.clientId != clientId) continue;
        if (sent.room != room) {
          throw const ChatFailure(ChatFailureKind.refused);
        }
        return sent;
      }
    }
    final message = addText(
      eventId,
      authorId: callerId,
      body: body.trim(),
      clientId: clientId,
      replyToId: replyToId,
      mentions: mentions,
    );
    announce(eventId);
    return message;
  }

  @override
  Future<void> delete(ChatRoom room, String messageId) async {
    deletes.add(messageId);
    await _check(deleteFailure);
    final message = _find(messageId);
    if (message == null) throw const ChatFailure(ChatFailureKind.notFound);
    if (message.isSystem || message.authorId != callerId) {
      throw const ChatFailure(ChatFailureKind.notYours);
    }
    _messages[message.room.storageKey]!.remove(message);
    deleted.add(messageId);
    announceDelete();
  }

  @override
  Future<void> report(ChatRoom room, String messageId) async {
    reports.add(messageId);
    await _check(reportFailure);
    final message = _find(messageId);
    if (message == null) throw const ChatFailure(ChatFailureKind.notFound);
    if (message.isSystem || message.authorId == callerId) {
      throw const ChatFailure(ChatFailureKind.notReportable);
    }
    reported.add(messageId);
  }

  @override
  Future<bool> setMuted(ChatRoom room, {required bool muted}) async {
    final eventId = room.storageKey;
    mutes.add((eventId: eventId, muted: muted));
    await _check(muteFailure);
    if (muted) {
      this.muted.add(eventId);
    } else {
      this.muted.remove(eventId);
    }
    return muted;
  }

  @override
  Future<DateTime?> markRead(ChatRoom room) async {
    final eventId = room.storageKey;
    reads.add(eventId);
    await markReadHold?.future;
    await _check(readFailure);
    final before = readAt[eventId];
    readAt[eventId] = _now().toUtc();
    return before;
  }

  @override
  Future<ChatSummary> summary(ChatRoom room) async {
    final eventId = room.storageKey;
    summaryReads++;
    await _check(summaryFailure);
    final given = summaries[eventId];
    if (given != null) return given;
    final shown = [
      for (final message in messagesIn(eventId))
        if (!reported.contains(message.id)) message,
    ];
    final read = readAt[eventId];
    return ChatSummary(
      last: shown.isEmpty ? null : shown.last,
      unreadCount: shown
          .where(
            (message) =>
                (read == null || message.sentAt.isAfter(read)) &&
                message.authorId != callerId &&
                message.line?.actorId != callerId,
          )
          .length,
      muted: muted.contains(eventId),
      readAt: read,
    );
  }

  @override
  Stream<void> changes(ChatRoom room) {
    final eventId = room.storageKey;
    StreamSubscription<String?>? heard;
    late final StreamController<void> out;
    out = StreamController<void>(
      onListen: () {
        listening.add(eventId);
        heard = _announced.stream
            .where((id) => _reachable && (id == null || id == eventId))
            .listen((_) => out.add(null));
        if (signalsOnJoin) {
          scheduleMicrotask(() {
            if (!out.isClosed && _reachable) out.add(null);
          });
        }
      },
      onCancel: () async {
        listening.remove(eventId);
        await heard?.cancel();
      },
    );
    return out.stream;
  }

  @override
  Stream<ChatReactionChange> reactionChanges(ChatRoom room) =>
      _reactionsAnnounced.stream
          .where(
            (heard) =>
                _reachable &&
                (heard.eventId == null || heard.eventId == room.storageKey),
          )
          .map((heard) => heard.change);

  /// Keeps each chat oldest first, a message sent at the same moment as
  /// another after it.
  ChatMessage _put(ChatMessage message) {
    _made++;
    final messages = _messages[message.room.storageKey] ??= [];
    final at = messages.indexWhere(
      (kept) => kept.sentAt.isAfter(message.sentAt),
    );
    messages.insert(at < 0 ? messages.length : at, message);
    return message;
  }

  String _nextId() => 'message-${_made + 1}';

  /// The chat a key names: the fake keeps each chat, and records each
  /// call, by its room's `ChatRoom.storageKey`, which for an event's chat
  /// is the event's id, so a test names an event's chat by its id alone.
  static ChatRoom roomOf(String key) => key.startsWith(_groupKey)
      ? ChatRoom.group(key.substring(_groupKey.length))
      : ChatRoom.event(key);

  static final _groupKey = const ChatRoom.group('').storageKey;

  ChatMessage? _find(String id) {
    for (final messages in _messages.values) {
      for (final message in messages) {
        if (message.id == id) return message;
      }
    }
    return null;
  }

  Future<void> _check(ChatFailure? failure) async {
    await hold?.future;
    if (!_reachable) throw const ChatFailure(ChatFailureKind.offline);
    if (failure != null) throw failure;
  }
}
