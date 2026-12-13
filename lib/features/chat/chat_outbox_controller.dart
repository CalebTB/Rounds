import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../core/auth/auth_providers.dart';
import '../../core/clock/clock_provider.dart';
import '../../core/connectivity/connectivity_providers.dart';
import '../../core/ids/id_maker_provider.dart';
import 'chat_message.dart';
import 'chat_outbox.dart';
import 'chat_providers.dart';
import 'chat_repository.dart';

/// The messages typed on this phone that the server hasn't taken yet, as
/// the thread shows them under the sent ones: "Waiting to send", "Not
/// sent. Tap to retry.", or, while one is on its way, its time
/// (MvpChatOffline, MvpChatFailed, Motion 21).
@immutable
class ChatOutboxState {
  const ChatOutboxState({this.entries = const [], this.sending = const {}});

  /// Every waiting message, in every chat and from anyone who signed in
  /// on this phone, oldest first.
  final List<ChatOutboxEntry> entries;

  /// The client ids of those on their way to the server now.
  final Set<String> sending;

  /// [authorId]'s waiting messages in the event's chat, oldest first.
  List<ChatOutboxEntry> inChat(String eventId, String? authorId) => [
    for (final entry in entries)
      if (entry.eventId == eventId && entry.authorId == authorId) entry,
  ];
}

/// How a send ended.
enum ChatSendOutcome {
  /// The server took it.
  sent,

  /// The phone is offline: it waits, and goes when the phone is back.
  waiting,

  /// It failed while the phone was online: "Not sent. Tap to retry."
  failed,

  /// It can never go, and is gone from the outbox: the event was
  /// cancelled ([ChatFailureKind.cancelled]), or isn't there for the
  /// sender any more.
  dropped,
}

/// A send's end, with why it failed or was dropped.
typedef ChatSendResult = ({ChatSendOutcome outcome, ChatFailureKind? failure});

/// Every message typed on this phone goes through here, from the chat
/// screen and from the app-wide sender alike (`ChatOutboxSending`), so one
/// is never on its way twice at once.
///
/// A message goes into the phone's outbox (`ChatOutbox`) before it is
/// sent, with a fresh client id (`IdMaker`), so it survives the app
/// closing (Caleb, Dec 2). Every try sends that same client id, and the
/// server returns the first message for a repeated one, so it never posts
/// twice. It leaves the outbox once the server has taken it, or once it
/// can never go.
///
/// A waiting reply whose original was deleted before it went is sent as a
/// plain message, without the reply, rather than failing for good.
///
/// Only the signed-in person's own entries are sent: on a phone where
/// "Sign in as" changed who is signed in, another person's wait for them.
final chatOutboxControllerProvider =
    NotifierProvider<ChatOutboxController, ChatOutboxState>(
      ChatOutboxController.new,
    );

class ChatOutboxController extends Notifier<ChatOutboxState> {
  final _sent = StreamController<ChatMessage>.broadcast(sync: true);
  final _attempts = <String, Future<ChatSendResult>>{};
  Future<void>? _loaded;
  Future<void>? _draining;
  bool _drainAgain = false;

  /// Each message the server takes from this phone, as it lands, so an
  /// open thread shows it in its waiting bubble's place at once.
  Stream<ChatMessage> get sent => _sent.stream;

  @override
  ChatOutboxState build() {
    ref.onDispose(_sent.close);
    _loaded = _load();
    return const ChatOutboxState();
  }

  /// Puts [body] in the outbox as the signed-in person's message in the
  /// event's chat, answering [replyToId] and naming [mentions] when given,
  /// then sends it. Null when nobody is signed in.
  Future<ChatSendResult?> write(
    String eventId,
    String body, {
    String? replyToId,
    List<String> mentions = const [],
  }) async {
    final authorId = ref.read(currentPersonProvider)?.id;
    if (authorId == null) return null;
    final entry = ChatOutboxEntry(
      clientId: ref.read(idMakerProvider).newId(),
      eventId: eventId,
      authorId: authorId,
      body: body,
      createdAt: ref.read(clockProvider).now().toUtc(),
      replyToId: replyToId,
      mentions: List.unmodifiable(mentions),
    );
    await _keep(entry);
    return attempt(entry.clientId);
  }

  /// Sends the entry with [clientId], with its same client id: a waiting
  /// one, or a failed one tapped to try again. A send already on its way
  /// isn't started twice; this waits for it.
  Future<ChatSendResult> attempt(String clientId) {
    final running = _attempts[clientId];
    if (running != null) return running;
    final attempt = _attempt(clientId);
    _attempts[clientId] = attempt;
    unawaited(attempt.whenComplete(() => _attempts.remove(clientId)));
    return attempt;
  }

  /// Sends the signed-in person's waiting messages, one at a time, oldest
  /// first, while the phone is online. Failed ones wait for a tap. Asked
  /// again while it runs, it goes round once more when it ends.
  Future<void> drain() {
    final running = _draining;
    if (running != null) {
      _drainAgain = true;
      return running;
    }
    final draining = _drainAll().whenComplete(() => _draining = null);
    _draining = draining;
    return draining;
  }

  Future<void> _drainAll() async {
    await _loaded;
    do {
      _drainAgain = false;
      final me = ref.read(currentPersonProvider)?.id;
      final waiting = [
        for (final entry in state.entries)
          if (entry.authorId == me && !entry.failed) entry.clientId,
      ];
      for (final clientId in waiting) {
        if (!ref.mounted || !_online) return;
        await attempt(clientId);
      }
    } while (_drainAgain && ref.mounted);
  }

  Future<ChatSendResult> _attempt(String clientId) async {
    await _loaded;
    var entry = _entry(clientId);
    if (entry == null || !ref.mounted) {
      return (outcome: ChatSendOutcome.sent, failure: null);
    }
    if (entry.authorId != ref.read(currentPersonProvider)?.id) {
      return (outcome: ChatSendOutcome.waiting, failure: null);
    }
    if (entry.failed) {
      entry = entry.withFailed(false);
      await _keep(entry);
    }
    if (!_online) return (outcome: ChatSendOutcome.waiting, failure: null);
    _setSending(clientId, sending: true);
    try {
      final message = await ref
          .read(chatRepositoryProvider)
          .send(
            eventId: entry.eventId,
            clientId: clientId,
            body: entry.body,
            replyToId: entry.replyToId,
            mentions: entry.mentions,
          );
      if (ref.mounted) _sent.add(message);
      await _forget(clientId);
      return (outcome: ChatSendOutcome.sent, failure: null);
    } on ChatFailure catch (failure) {
      // The message it answers was deleted while it waited: it goes as a
      // plain message instead, with its same client id (chat piece 1).
      if (failure.kind == ChatFailureKind.replyGone &&
          entry.replyToId != null) {
        await _keep(entry.withoutReply());
        return _attempt(clientId);
      }
      return _failed(entry, failure.kind);
    } on Exception {
      return _failed(entry, ChatFailureKind.offline);
    } finally {
      _setSending(clientId, sending: false);
    }
  }

  /// A send that didn't go: dropped when it never can, waiting when the
  /// phone went offline meanwhile, failed otherwise.
  Future<ChatSendResult> _failed(
    ChatOutboxEntry entry,
    ChatFailureKind kind,
  ) async {
    switch (kind) {
      case ChatFailureKind.cancelled ||
          ChatFailureKind.notFound ||
          ChatFailureKind.notMember:
        await _forget(entry.clientId);
        return (outcome: ChatSendOutcome.dropped, failure: kind);
      case _ when !_online:
        return (outcome: ChatSendOutcome.waiting, failure: kind);
      case _:
        await _keep(entry.withFailed(true));
        return (outcome: ChatSendOutcome.failed, failure: kind);
    }
  }

  /// Whether the phone is online. Until it has said, it is taken to be.
  bool get _online => ref.read(isOnlineProvider).value ?? true;

  ChatOutboxEntry? _entry(String clientId) {
    for (final entry in state.entries) {
      if (entry.clientId == clientId) return entry;
    }
    return null;
  }

  void _setSending(String clientId, {required bool sending}) {
    if (!ref.mounted) return;
    final now = {...state.sending};
    if (sending) {
      now.add(clientId);
    } else {
      now.remove(clientId);
    }
    state = ChatOutboxState(entries: state.entries, sending: now);
  }

  /// Adds [entry], or puts it in place of the one with its client id, here
  /// and in the phone's outbox.
  Future<void> _keep(ChatOutboxEntry entry) async {
    if (!ref.mounted) return;
    final entries = [
      for (final kept in state.entries)
        if (kept.clientId != entry.clientId) kept,
      entry,
    ]..sort((a, b) => a.createdAt.compareTo(b.createdAt));
    state = ChatOutboxState(entries: entries, sending: state.sending);
    await _stored(() => ref.read(chatOutboxProvider).put(entry));
  }

  /// Takes the entry with [clientId] out, here and in the phone's outbox.
  Future<void> _forget(String clientId) async {
    if (!ref.mounted) return;
    state = ChatOutboxState(
      entries: [
        for (final kept in state.entries)
          if (kept.clientId != clientId) kept,
      ],
      sending: state.sending,
    );
    await _stored(() => ref.read(chatOutboxProvider).remove(clientId));
  }

  /// What the phone kept when the app last closed, with anything written
  /// since.
  Future<void> _load() async {
    final kept = await _stored(() => ref.read(chatOutboxProvider).all());
    if (kept == null || !ref.mounted) return;
    final known = {for (final entry in state.entries) entry.clientId};
    state = ChatOutboxState(
      entries: [
        for (final entry in kept)
          if (!known.contains(entry.clientId)) entry,
        ...state.entries,
      ]..sort((a, b) => a.createdAt.compareTo(b.createdAt)),
      sending: state.sending,
    );
  }

  /// The phone's storage, best effort: when it can't be read or written,
  /// the message still waits and sends while the app stays open.
  static Future<T?> _stored<T>(Future<T> Function() storage) async {
    try {
      return await storage();
    } on Exception {
      return null;
    }
  }
}
