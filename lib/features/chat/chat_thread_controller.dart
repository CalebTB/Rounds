import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../core/auth/auth_providers.dart';
import 'chat_message.dart';
import 'chat_outbox_controller.dart';
import 'chat_providers.dart';
import 'chat_repository.dart';
import 'chat_thread.dart';
import 'chat_thread_copy.dart';

/// Where one chat's load stands: what it shows, whether its first load
/// runs, and whether that failed with nothing to show (`LoadView`).
@immutable
class ChatThreadState {
  const ChatThreadState({
    this.thread,
    this.working = false,
    this.failed = false,
  });

  final ChatThread? thread;
  final bool working;
  final bool failed;
}

/// One event's chat while its screen is open, by the event's id (MvpChat).
final chatThreadProvider = NotifierProvider.autoDispose
    .family<ChatThreadController, ChatThreadState, String>(
      ChatThreadController.new,
    );

/// Opens the chat: marks it read, which says where the New line goes
/// (the last read before this one), and reads the messages, the ones the
/// signed-in person reported, and whether they muted it.
///
/// Afterwards it reads again quietly, keeping what shows: for each change
/// heard live ([heard], which marks it read again too), after a Delete or
/// a Report, and when one of this phone's messages lands. Only the latest
/// read is kept, so one that started before a message landed never takes
/// it away again. The New line stays where it opened.
///
/// Each read that lands is kept on the phone (`ChatThreadCopies`). A read
/// that fails never takes away a thread that shows: offline, the thread
/// and its box stay, and sends wait. With nothing showing yet, the chat
/// opens from the phone's copy, with no New line, and fails only with no
/// copy either (Sprint 9's phone finding 5).
///
/// When the screen closes it marks the chat read once more, and the event
/// page's Chat card reads its count again (`chatSummaryProvider`).
class ChatThreadController extends Notifier<ChatThreadState> {
  ChatThreadController(this.eventId);

  final String eventId;

  int _reads = 0;
  bool _opened = false;

  /// The one opening mark, started by the first read: when the chat was
  /// read before this visit, and whether that is known. Every read until
  /// one lands waits on this same mark, so a read started meanwhile, by
  /// the live channel's join signal say, never marks the chat read a
  /// second time and takes the New line's place from it (Sprint 9's
  /// phone finding 4).
  Future<({bool known, DateTime? at})>? _opening;
  String? _firstUnreadId;

  @override
  ChatThreadState build() {
    final repository = ref.read(chatRepositoryProvider);
    final container = ref.container;
    final landed = ref
        .read(chatOutboxControllerProvider.notifier)
        .sent
        .listen(_landed);
    ref.onDispose(() {
      unawaited(landed.cancel());
      if (!_opened) return;
      unawaited(
        _markRead(
          repository,
        ).then((_) => container.invalidate(chatSummaryProvider(eventId))),
      );
    });
    unawaited(_show());
    return const ChatThreadState(working: true);
  }

  /// Tries a failed or given-up first load again.
  void retry() {
    state = ChatThreadState(
      thread: state.thread,
      working: true,
      failed: state.failed,
    );
    unawaited(_show());
  }

  /// Reads the chat again, keeping what shows; when that fails, what
  /// shows stays.
  Future<void> refresh() => _show();

  /// A change heard live: reads again, and marks the chat read, since the
  /// person is looking at it.
  Future<void> heard() async {
    await refresh();
    if (!ref.mounted || !_opened) return;
    await _markRead(ref.read(chatRepositoryProvider));
    if (ref.mounted) ref.invalidate(chatSummaryProvider(eventId));
  }

  /// Mutes or unmutes the chat's pushes, showing it at once. False when
  /// the server didn't take it, and the bell is back as it was.
  Future<bool> setMuted(bool muted) async {
    final before = state.thread;
    if (before == null) return false;
    state = ChatThreadState(thread: before.copyWith(muted: muted));
    try {
      final saved = await ref
          .read(chatRepositoryProvider)
          .setMuted(eventId, muted: muted);
      final now = state.thread;
      if (ref.mounted && now != null) {
        state = ChatThreadState(thread: now.copyWith(muted: saved));
        ref.invalidate(chatSummaryProvider(eventId));
      }
      return true;
    } on ChatFailure {
      final now = state.thread;
      if (ref.mounted && now != null) {
        state = ChatThreadState(thread: now.copyWith(muted: before.muted));
      }
      return false;
    }
  }

  /// Reads the chat and shows it, keeping a copy on the phone; when that
  /// fails, [_couldNotRead].
  Future<void> _show() async {
    final ChatThread? thread;
    try {
      thread = await _read();
    } on ChatFailure {
      return _couldNotRead();
    } on ParallelWaitError<Object?, Object?> {
      return _couldNotRead();
    }
    if (thread == null || !ref.mounted) return;
    state = ChatThreadState(thread: thread);
    unawaited(_keepCopy(thread));
  }

  /// A read failed: what shows stays. With nothing showing yet, the copy
  /// on the phone shows, or, with none, the failure.
  Future<void> _couldNotRead() async {
    if (!ref.mounted) return;
    if (state.thread == null) {
      final copy = await _copy();
      if (!ref.mounted) return;
      if (copy != null && state.thread == null) {
        state = ChatThreadState(thread: copy.thread);
        return;
      }
    }
    final shown = state.thread;
    state = shown == null
        ? const ChatThreadState(failed: true)
        : ChatThreadState(thread: shown);
  }

  /// The signed-in person's copy of this chat on the phone, or null.
  Future<ChatThreadCopy?> _copy() async {
    final personId = ref.read(currentPersonProvider)?.id;
    if (personId == null) return null;
    final copies = ref.read(chatThreadCopiesProvider);
    try {
      return await copies.read(personId: personId, eventId: eventId);
    } on Exception {
      return null;
    }
  }

  /// Keeps [thread] on the phone, in place of the copy before, best
  /// effort: when the phone can't write it, the chat still works online.
  Future<void> _keepCopy(ChatThread thread) async {
    final personId = ref.read(currentPersonProvider)?.id;
    if (personId == null) return;
    final copies = ref.read(chatThreadCopiesProvider);
    try {
      await copies.keep(
        personId: personId,
        eventId: eventId,
        copy: ChatThreadCopy.of(thread),
      );
    } on Exception {
      return;
    }
  }

  /// One of this phone's messages landed: it shows in its waiting
  /// bubble's place at once, then the chat is read again.
  void _landed(ChatMessage message) {
    final thread = state.thread;
    if (message.eventId != eventId || thread == null || !ref.mounted) return;
    if (!thread.messages.any((shown) => shown.id == message.id)) {
      final messages = [...thread.messages, message]
        ..sort((a, b) => a.sentAt.compareTo(b.sentAt));
      state = ChatThreadState(thread: thread.copyWith(messages: messages));
    }
    unawaited(refresh());
  }

  /// The chat as the server has it now, or null when a later read has
  /// started since, whose answer wins.
  Future<ChatThread?> _read() async {
    final read = ++_reads;
    final repository = ref.read(chatRepositoryProvider);
    // Until the first read lands; read before the state is set, in build.
    final opening = !_opened;
    final (messages, reported, muted, readBefore) = await (
      repository.messages(eventId),
      repository.reportedMessageIds(),
      opening
          ? repository.summary(eventId).then((summary) => summary.muted)
          : Future.value(state.thread!.muted),
      _opening ??= _markOpening(repository),
    ).wait;
    if (read != _reads || !ref.mounted) return null;
    // The first read to land says whether it's muted; after it, the bell
    // as it shows, which a mute changes at once.
    final shownMuted = _opened ? state.thread?.muted : null;
    if (!_opened) {
      _opened = true;
      _firstUnreadId = readBefore.known
          ? ChatThread.firstUnread(
              messages,
              readBefore: readBefore.at,
              viewerId: ref.read(currentPersonProvider)?.id,
            )
          : null;
      ref.invalidate(chatSummaryProvider(eventId));
    }
    return ChatThread(
      messages: messages,
      reported: reported,
      muted: shownMuted ?? muted,
      firstUnreadId: _firstUnreadId,
    );
  }

  /// The opening mark: when the chat was read before, or not known when
  /// the mark didn't go through, and then the thread has no New line.
  Future<({bool known, DateTime? at})> _markOpening(
    ChatRepository repository,
  ) async {
    try {
      return (known: true, at: await repository.markRead(eventId));
    } on ChatFailure {
      return (known: false, at: null);
    }
  }

  Future<void> _markRead(ChatRepository repository) async {
    try {
      await repository.markRead(eventId);
    } on ChatFailure {
      return;
    }
  }
}
