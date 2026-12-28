import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../core/auth/auth_providers.dart';
import '../../core/clock/clock_provider.dart';
import '../../core/config/group_limits.dart';
import '../../core/config/group_limits_providers.dart';
import '../../core/connectivity/connectivity_providers.dart';
import '../chat_cards/chat_cards_providers.dart';
import '../chat_cards/chat_room_cards.dart';
import '../events/events_providers.dart';
import 'chat_any_emoji.dart';
import 'chat_clearing.dart';
import 'chat_message.dart';
import 'chat_outbox_controller.dart';
import 'chat_pages.dart';
import 'chat_past.dart';
import 'chat_providers.dart';
import 'chat_reaction_edits.dart';
import 'chat_repository.dart';
import 'chat_thread.dart';
import 'chat_thread_copy.dart';
import 'event_chat_days.dart';

/// Where one chat's load stands: what it shows, whether its first load
/// runs, and whether that failed with nothing to show (`LoadView`).
@immutable
class ChatThreadState {
  const ChatThreadState({
    this.thread,
    this.working = false,
    this.failed = false,
    this.past = false,
  });

  final ChatThread? thread;
  final bool working;
  final bool failed;

  /// Whether [thread] is a stretch of the past, opened on an old message
  /// (search-1 Part C): there are newer messages it doesn't hold, and
  /// its last one is not the chat's newest.
  final bool past;
}

/// Whether the signed-in person can react now: only online (chat piece 1:
/// offline the reaction row is dimmed and does nothing). While the phone's
/// first answer loads it reads as online, as the offline banner does.
final chatCanReactProvider = Provider.autoDispose<bool>(
  (ref) => ref.watch(isOnlineProvider).value ?? true,
);

/// One chat while its screen is open, by its room (MvpChat).
final chatThreadProvider = NotifierProvider.autoDispose
    .family<ChatThreadController, ChatThreadState, ChatRoom>(
      ChatThreadController.new,
    );

/// Opens the chat: marks it read, which says where the New line goes
/// (the last read before this one), and reads the newest page of messages
/// (`chatPageSize`), the ones the signed-in person reported, and whether
/// they muted it. Scrolling up reads the pages before it ([loadOlder]).
///
/// Afterwards it reads again quietly, keeping what shows: for each change
/// heard live ([heard], which marks it read again too), after a Delete or
/// a Report, and when one of this phone's messages lands. Only the latest
/// read is kept, so one that started before a message landed never takes
/// it away again. Each read again is of the newest page, which replaces
/// what shows over its stretch of time, the older pages read staying
/// (`mergeNewestPage`). The New line stays where it opened.
///
/// Each read that lands is kept on the phone (`ChatThreadCopies`), with
/// when the server clears the chat, once the event and the limits are
/// known. A crew chat's copy goes by its group's limits
/// (`groupLimitsProvider`), and is kept again when they land or change.
/// A read
/// that fails never takes away a thread that shows: offline, the thread
/// and its box stay, and sends wait. With nothing showing yet, the chat
/// opens from the phone's copy, with no New line, and fails only with no
/// copy either (Sprint 9's phone finding 5).
///
/// The event and date poll cards in each page are read with it
/// (`ChatRoomCards`, Chat piece 7): a page shows once its new cards are
/// read, or after the quiet wait, with skeletons for those still on their
/// way. The cards are kept until the screen closes.
///
/// When the screen closes it marks the chat read once more, and the event
/// page's Chat card reads its count again (`chatSummaryProvider`).
///
/// Reactions (chat piece 1) change one message in place, never reading
/// again: the signed-in person's own at once as they pick it ([react],
/// [takeBack]), put back if the server doesn't take it, and a friend's as
/// it is heard ([heardReaction]).
///
/// Opened on an old message, as a search result opens one (search-1 Part
/// C, [showAround]), it shows the stretch of the past around it instead,
/// and reads on in both directions from there ([loadOlder], [loadNewer]).
/// Until it gets to the newest messages, by reading on or by
/// [showNewest], it is not the chat as it stands: nothing is marked read,
/// no copy is kept, and what is heard live or lands from the outbox is
/// left for then.
class ChatThreadController extends Notifier<ChatThreadState> {
  ChatThreadController(this.room);

  /// The chat it holds: an event's, or a group's crew chat.
  final ChatRoom room;

  int _reads = 0;
  bool _opened = false;

  /// Whether there may be messages before the oldest showing, and whether
  /// a read of them runs.
  bool _hasOlder = false;
  bool _loadingOlder = false;

  /// The message the thread is open around while it shows a stretch of
  /// the past ([showAround]); null at the newest. And, in the past, whether
  /// a read of the messages after the last showing runs.
  String? _aroundId;
  bool _loadingNewer = false;

  /// What showed at the newest when a thread already open went into the
  /// past, as when its crew chat's own search found the message: it shows
  /// again as it was once the past is left.
  ({ChatThread thread, bool hasOlder})? _newestKept;

  /// Whether the thread was made to open on an old message, with no other
  /// screen showing it at the newest.
  bool _madeForPast = false;

  /// Whether a read of the past again runs, and whether it was asked for
  /// once more meanwhile: one read at a time, however busy the chat.
  bool _rereading = false;
  bool _rereadAgain = false;

  /// Whether something was heard live, or landed from the outbox, while
  /// the thread showed the past: the newest messages are read again once
  /// it is left.
  bool _missed = false;

  /// Whether what shows came from the server, so a read of the newest
  /// page is laid over it; false for the phone's copy, which the first
  /// read replaces whole.
  bool _shownIsRead = false;

  bool get _past => _aroundId != null;

  /// The one opening mark, started by the first read: when the chat was
  /// read before this visit, and whether that is known. Every read until
  /// one lands waits on this same mark, so a read started meanwhile, by
  /// the live channel's join signal say, never marks the chat read a
  /// second time and takes the New line's place from it (Sprint 9's
  /// phone finding 4).
  Future<({bool known, DateTime? at})>? _opening;
  String? _firstUnreadId;

  /// The signed-in person's reactions on their way to the server, by
  /// message id (null for a take-back), laid over every read that lands
  /// meanwhile; and each message's latest such call, so only it settles.
  final _pending = <String, ChatReaction?>{};
  final _reactCalls = <String, int>{};

  /// Friends' reactions heard while a page read waits for its cards: laid
  /// over that page, which was read before them.
  final _heardWaiting = <ChatReactionChange>[];
  int _waitingForCards = 0;

  /// The cards in this chat, kept while it is open.
  ChatRoomCards get _cards => ref.read(chatRoomCardsProvider(room).notifier);

  @override
  ChatThreadState build() {
    final repository = ref.read(chatRepositoryProvider);
    final container = ref.container;
    final landed = ref
        .read(chatOutboxControllerProvider.notifier)
        .sent
        .listen(_landed);
    // Holds the chat's cards for as long as it is open.
    ref.listen(chatRoomCardsProvider(room), (_, _) {});
    if (room case GroupChatRoom(:final groupId)) _keepCopyByLimits(groupId);
    ref.onDispose(() {
      unawaited(landed.cancel());
      if (!_opened) return;
      unawaited(
        _markRead(
          repository,
        ).then((_) => container.invalidate(chatSummaryProvider(room))),
      );
    });
    // Made to open on an old message, it waits for [showAround].
    _madeForPast = ref.read(chatPastAsksProvider).has(room);
    if (!_madeForPast) unawaited(_show());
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
  /// shows stays. In the past it reads that stretch again.
  Future<void> refresh() => _past ? _readPastAgain() : _show();

  /// Opens the thread on the message [messageId]. One the open chat
  /// already shows is only looked for, in case it has gone, and the thread
  /// stays as it is; one the thread is open around already is there.
  /// Otherwise it reads up to [chatAroundEach] messages either side of it
  /// and shows them, whatever showed before. When the newest messages are
  /// among them the chat is simply open, further up, and is read from then
  /// on as any chat is; when not, it shows that stretch of the past
  /// ([ChatThreadState.past]).
  ///
  /// Nothing changes when the message is [ChatFound.gone] or the read
  /// [ChatFound.failed]: what showed still shows, and a thread made for
  /// this has read nothing. The same when it isn't [wanted] any more once
  /// it has been read: whoever asked has gone on to something else, and a
  /// chat open under them stays as it is.
  Future<ChatFound> showAround(
    String messageId, {
    bool Function()? wanted,
  }) async {
    if (_aroundId == messageId && state.thread != null) return ChatFound.shown;
    final repository = ref.read(chatRepositoryProvider);
    final ({List<ChatMessage> messages, bool hasOlder, bool hasNewer})? past;
    final Set<String> reported;
    final bool muted;
    try {
      final found = await repository.message(room, messageId);
      if (!ref.mounted) return ChatFound.failed;
      if (found == null || found.room != room) return ChatFound.gone;
      if (_opened && _shows(messageId)) return ChatFound.shown;
      (past, reported, muted) = await (
        ChatPastReader(repository, room).around(found),
        repository.reportedMessageIds(),
        state.thread == null
            ? repository.summary(room).then((summary) => summary.muted)
            : Future.value(state.thread!.muted),
      ).wait;
    } on ChatFailure {
      return ChatFound.failed;
    } on ParallelWaitError<Object?, Object?> {
      return ChatFound.failed;
    }
    if (!ref.mounted) return ChatFound.failed;
    // Deleted between the two reads.
    if (past == null) return ChatFound.gone;
    final messages = past.messages;
    await _cards.readWith(messages);
    if (!ref.mounted || !(wanted?.call() ?? true)) return ChatFound.failed;
    final atNewest = _past ? null : state.thread;
    final hadOlder = _hasOlder;
    // Any read of the newest page under way has lost its place.
    _reads++;
    _hasOlder = past.hasOlder;
    _shownIsRead = true;
    final thread = ChatThread(
      messages: messages,
      reported: reported,
      muted: state.thread?.muted ?? muted,
      firstUnreadId: _firstUnreadId,
    );
    if (!past.hasNewer) {
      // The newest messages are among them.
      _leavePast();
      state = ChatThreadState(thread: thread);
      unawaited(_show());
      return ChatFound.shown;
    }
    if (atNewest != null && _opened) {
      _newestKept = (thread: atNewest, hasOlder: hadOlder);
    }
    _aroundId = messageId;
    state = ChatThreadState(thread: thread, past: true);
    return ChatFound.shown;
  }

  bool _shows(String messageId) =>
      state.thread?.messages.any((message) => message.id == messageId) ?? false;

  /// In the past, reads the messages after the last one showing and puts
  /// them under it; one read at a time. When there are no more, the
  /// thread has got to the newest and is the chat as it stands again:
  /// read from then on as any chat is, and marked read. False when the
  /// read failed, as for [loadOlder]; true otherwise, as at the newest,
  /// where there is nothing to read.
  Future<bool> loadNewer() async {
    final newest = state.thread?.messages.lastOrNull;
    if (!_past || _loadingNewer || newest == null) return true;
    _loadingNewer = true;
    try {
      final newer = await ChatPastReader(
        ref.read(chatRepositoryProvider),
        room,
      ).pageAfter(newest);
      if (!ref.mounted) return true;
      await _cards.readWith(newer.messages);
      final thread = state.thread;
      if (!ref.mounted ||
          !_past ||
          thread?.messages.lastOrNull?.id != newest.id) {
        return true;
      }
      state = _showing(
        thread!.copyWith(
          messages: appendNewerPage(thread.messages, newer.messages),
        ),
      );
      if (!newer.hasNewer) _joinNewest();
      return true;
    } on ChatFailure {
      return false;
    } finally {
      _loadingNewer = false;
    }
  }

  /// Leaves the past for the newest messages, as the round arrow does
  /// (V2SearchFoundCrew): what showed at the newest before shows again, or
  /// the newest page is read, and the chat is marked read as it is when
  /// it opens. When that read fails the phone's copy shows, as for a chat
  /// opened offline; false with none, and the past still shows. True at
  /// the newest already.
  Future<bool> showNewest() async {
    if (!_past) return true;
    if (_showKeptNewest()) {
      unawaited(heard());
      return true;
    }
    final ChatThread? thread;
    try {
      thread = await _read(startOver: true);
    } on ChatFailure {
      return _showCopyOfNewest();
    } on ParallelWaitError<Object?, Object?> {
      return _showCopyOfNewest();
    }
    if (!ref.mounted) return false;
    if (thread == null) return !_past;
    final missed = _missed;
    _leavePast();
    state = ChatThreadState(thread: thread);
    unawaited(missed ? _show() : _keepCopy(thread));
    return true;
  }

  /// Leaves the past for the phone's copy of the newest messages, if it
  /// has one, until they can be read.
  Future<bool> _showCopyOfNewest() async {
    if (!ref.mounted) return false;
    final copy = await _copy();
    if (!ref.mounted || copy == null) return false;
    if (!_past) return true;
    await _cards.readWith(copy.thread.messages);
    if (!ref.mounted) return false;
    if (!_past) return true;
    _leavePast();
    _shownIsRead = false;
    _hasOlder = false;
    state = ChatThreadState(thread: copy.thread);
    return true;
  }

  /// A screen has opened the chat at its newest. A thread another screen
  /// has in the past, as when a push opens the chat over it, goes to the
  /// newest; one made to open on an old message that is still being read
  /// opens as any does.
  void openedAtNewest() {
    final waiting = _madeForPast && !_past && state.thread == null;
    _madeForPast = false;
    if (_past) {
      unawaited(showNewest());
    } else if (waiting) {
      unawaited(_show());
    }
  }

  /// The screen that opened the past has closed, or never came. A thread
  /// another screen still shows, the crew chat its search was opened from,
  /// goes back to what it showed at the newest; one nobody else shows goes
  /// with its screen, having marked nothing read.
  void leavePast() {
    if (!ref.mounted || !_past) return;
    if (_showKeptNewest()) {
      unawaited(_show());
      return;
    }
    if (_madeForPast) return;
    // The other screen was still waiting for its first page.
    _leavePast();
    _shownIsRead = false;
    state = const ChatThreadState(working: true);
    unawaited(_show());
  }

  /// Shows again what showed at the newest before the past ([_newestKept]),
  /// to be read again quietly. False with nothing kept.
  bool _showKeptNewest() {
    final kept = _newestKept;
    final shown = state.thread;
    if (kept == null || shown == null) return false;
    _leavePast();
    _hasOlder = kept.hasOlder;
    state = ChatThreadState(
      thread: kept.thread.copyWith(
        reported: shown.reported,
        muted: shown.muted,
      ),
    );
    return true;
  }

  void _leavePast() {
    _aroundId = null;
    _newestKept = null;
    _missed = false;
  }

  /// The past has been read on to the newest messages: from here it is
  /// the chat as it stands. The newest page is read over it, which marks
  /// the chat read.
  void _joinNewest() {
    final thread = state.thread;
    _leavePast();
    if (thread != null) state = ChatThreadState(thread: thread);
    // The first read of the newest page marks it read itself.
    unawaited(_opened ? heard() : _show());
  }

  /// Reads the stretch of the past showing again, from its first message to
  /// its last, and the reports: after a Delete or a Report in it, and for
  /// each change heard live, so a message someone else deletes goes too.
  /// Best effort: when it fails, or the stretch has changed meanwhile, what
  /// shows stays. Only when the whole of it has gone, its chat cleared, does
  /// the thread go to the newest.
  Future<void> _readPastAgain() async {
    _rereadAgain = true;
    if (_rereading) return;
    _rereading = true;
    try {
      while (_rereadAgain && ref.mounted && _past) {
        _rereadAgain = false;
        await _rereadStretch();
      }
    } finally {
      _rereading = false;
    }
  }

  Future<void> _rereadStretch() async {
    final shown = state.thread?.messages;
    final first = shown?.firstOrNull;
    if (shown == null || first == null) return;
    final repository = ref.read(chatRepositoryProvider);
    final ({List<ChatMessage> messages, bool hasNewer}) stretch;
    final Set<String> reported;
    var reactions = const <ChatReactionChange>[];
    try {
      (stretch, reported) = await (
        ChatPastReader(repository, room).stretch(first, shown.last),
        repository.reportedMessageIds(),
      ).wait;
      if (ref.mounted) reactions = await _readCards(stretch.messages);
    } on ChatFailure {
      return;
    } on ParallelWaitError<Object?, Object?> {
      return;
    }
    final thread = state.thread;
    if (!ref.mounted || !_past || thread == null) return;
    // Read on meanwhile, either way: only the reports are taken.
    if (thread.messages.firstOrNull?.id != first.id ||
        thread.messages.lastOrNull?.id != shown.last.id) {
      state = _showing(thread.copyWith(reported: reported));
      return;
    }
    final viewerId = ref.read(currentPersonProvider)?.id;
    final still = reactions.fold([
      for (final message in stretch.messages)
        if (compareChatOrder(message, shown.last) <= 0) message,
    ], _withHeard);
    final messages = viewerId == null || _pending.isEmpty
        ? still
        : withPendingReactions(still, personId: viewerId, pending: _pending);
    state = _showing(thread.copyWith(messages: messages, reported: reported));
    if (messages.isEmpty) _joinNewest();
  }

  /// [thread] showing, in the past or at the newest as the thread is.
  ChatThreadState _showing(ChatThread thread) =>
      ChatThreadState(thread: thread, past: _past);

  /// Reads the page before the oldest message showing, when there may be
  /// one, and puts it in front; one read at a time. False when the read
  /// failed: what shows stays, and the thread tries again on the reader's
  /// next scroll. False too while the phone's copy of a chat longer than a
  /// page shows: there may be older ones it doesn't hold. True otherwise,
  /// as when there was nothing to read.
  Future<bool> loadOlder() async {
    final shown = state.thread?.messages;
    if (!_shownIsRead && (shown?.length ?? 0) >= chatPageSize) return false;
    final oldest = shown?.firstOrNull;
    if (!(_opened || _past) || !_hasOlder || _loadingOlder || oldest == null) {
      return true;
    }
    _loadingOlder = true;
    try {
      final older = await ref
          .read(chatRepositoryProvider)
          .messages(room, before: oldest);
      if (!ref.mounted) return true;
      await _cards.readWith(older);
      final thread = state.thread;
      // A read of the newest page since may have started the thread over.
      if (!ref.mounted || thread?.messages.firstOrNull?.id != oldest.id) {
        return true;
      }
      if (older.length < chatPageSize) _hasOlder = false;
      state = _showing(
        thread!.copyWith(messages: prependOlderPage(older, thread.messages)),
      );
      return true;
    } on ChatFailure {
      return false;
    } finally {
      _loadingOlder = false;
    }
  }

  /// A change heard live: reads again, and marks the chat read, since the
  /// person is looking at it. In the past they aren't: a new message waits
  /// until the newest are read, and only the stretch showing is read again.
  Future<void> heard() async {
    if (_past) {
      _missed = true;
      return _readPastAgain();
    }
    await refresh();
    if (!ref.mounted || !_opened) return;
    await _markRead(ref.read(chatRepositoryProvider));
    if (ref.mounted) ref.invalidate(chatSummaryProvider(room));
  }

  /// Mutes or unmutes the chat's pushes, showing it at once. False when
  /// the server didn't take it, and the bell is back as it was.
  Future<bool> setMuted(bool muted) async {
    final before = state.thread;
    if (before == null) return false;
    state = _showing(before.copyWith(muted: muted));
    try {
      final saved = await ref
          .read(chatRepositoryProvider)
          .setMuted(room, muted: muted);
      final now = state.thread;
      if (ref.mounted && now != null) {
        state = _showing(now.copyWith(muted: saved));
        ref.invalidate(chatSummaryProvider(room));
      }
      return true;
    } on ChatFailure {
      final now = state.thread;
      if (ref.mounted && now != null) {
        state = _showing(now.copyWith(muted: before.muted));
      }
      return false;
    }
  }

  /// Gives the message [reaction] as the signed-in person, in place of
  /// theirs before; picking the one they gave takes it back. It shows at
  /// once. False when it didn't go: offline ([chatCanReactProvider]),
  /// nothing to react to, or the server didn't take it, and then the
  /// message is back as it was, for the screen's toast.
  ///
  /// An emoji the server refuses because the group's Rounds+ has ended
  /// (`ChatPlusOnly`) also puts the message back, but is true: there is
  /// nothing to say or try again.
  Future<bool> react(String messageId, ChatReaction reaction) {
    final mine = _mineOn(messageId);
    return _setMine(messageId, mine == reaction ? null : reaction);
  }

  /// Takes the signed-in person's reaction on the message back, at once.
  /// False as for [react].
  Future<bool> takeBack(String messageId) => _setMine(messageId, null);

  /// A reaction heard live: changes its one message in place, if the
  /// thread holds it. The signed-in person's own, while one of theirs is
  /// on its way for that message, is left to that call.
  void heardReaction(ChatReactionChange change) {
    final thread = state.thread;
    if (thread == null || !ref.mounted) return;
    final viewerId = ref.read(currentPersonProvider)?.id;
    if (change.userId == viewerId && _pending.containsKey(change.messageId)) {
      return;
    }
    if (_waitingForCards > 0) _heardWaiting.add(change);
    _setMessages(thread, _withHeard(thread.messages, change));
  }

  static List<ChatMessage> _withHeard(
    List<ChatMessage> messages,
    ChatReactionChange change,
  ) => withReactionOn(
    messages,
    messageId: change.messageId,
    personId: change.userId,
    reaction: change.reaction,
  );

  ChatReaction? _mineOn(String messageId) {
    final viewerId = ref.read(currentPersonProvider)?.id;
    final message = state.thread?.messages
        .where((message) => message.id == messageId)
        .firstOrNull;
    return message?.reactions.of(viewerId);
  }

  /// Makes the signed-in person's reaction on the message [reaction] (null
  /// takes it back): shown at once, then sent; put back if it fails.
  Future<bool> _setMine(String messageId, ChatReaction? reaction) async {
    final viewerId = ref.read(currentPersonProvider)?.id;
    final message = state.thread?.messages
        .where((message) => message.id == messageId)
        .firstOrNull;
    if (viewerId == null || message == null || !canTakeReaction(message)) {
      return false;
    }
    if (!ref.read(chatCanReactProvider)) return false;
    final before = message.reactions.of(viewerId);
    if (before == reaction) return true;
    final call = (_reactCalls[messageId] ?? 0) + 1;
    _reactCalls[messageId] = call;
    _pending[messageId] = reaction;
    _applyMine(messageId, viewerId, reaction);
    final repository = ref.read(chatRepositoryProvider);
    try {
      if (reaction == null) {
        await repository.takeBack(room, messageId);
      } else {
        await repository.react(room, messageId, reaction);
      }
      if (_reactCalls[messageId] == call) _settle(messageId);
      return true;
    } on ChatFailure catch (failure) {
      // An emoji where the group's Rounds+ has ended: the limits are read
      // again, so the seventh spot goes, and nothing is said (limits-1).
      final plusOnly = failure is ChatPlusOnly;
      if (plusOnly && ref.mounted) unawaited(readChatLimitsAgain(ref, room));
      if (_reactCalls[messageId] != call || !ref.mounted) return plusOnly;
      _settle(messageId);
      _applyMine(messageId, viewerId, before);
      return plusOnly;
    }
  }

  void _settle(String messageId) {
    _pending.remove(messageId);
    _reactCalls.remove(messageId);
  }

  void _applyMine(String messageId, String viewerId, ChatReaction? reaction) {
    final thread = state.thread;
    if (thread == null || !ref.mounted) return;
    _setMessages(
      thread,
      withReactionOn(
        thread.messages,
        messageId: messageId,
        personId: viewerId,
        reaction: reaction,
      ),
    );
  }

  /// Shows [messages] in [thread]'s place, as is: nothing read again, the
  /// list never jumping.
  void _setMessages(ChatThread thread, List<ChatMessage> messages) {
    if (identical(messages, thread.messages)) return;
    state = _showing(thread.copyWith(messages: messages));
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
    if (thread == null || !ref.mounted || _past) return;
    state = ChatThreadState(thread: thread);
    unawaited(_keepCopy(thread));
  }

  /// A read failed: what shows stays. With nothing showing yet, the copy
  /// on the phone shows, or, with none, the failure.
  Future<void> _couldNotRead() async {
    if (!ref.mounted || _past) return;
    if (state.thread == null) {
      final copy = await _copy();
      if (!ref.mounted) return;
      if (copy != null) await _cards.readWith(copy.thread.messages);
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
      return await copies.read(personId: personId, room: room);
    } on Exception {
      return null;
    }
  }

  /// Keeps [thread] on the phone, in place of the copy before, best
  /// effort: when the phone can't write it, the chat still works online.
  /// A crew chat's locked messages are left out ([_unlocked]). A stretch of
  /// the past is never kept: the copy is of the newest messages.
  Future<void> _keepCopy(ChatThread thread) async {
    final personId = ref.read(currentPersonProvider)?.id;
    if (personId == null || _past) return;
    final copies = ref.read(chatThreadCopiesProvider);
    final kept = _unlocked(thread);
    try {
      await copies.keep(
        personId: personId,
        room: room,
        copy: ChatThreadCopy.of(kept, clearsAt: _clearsAt(kept)),
      );
    } on Exception {
      return;
    }
  }

  /// A crew chat's copy says when it clears from its group's limits and
  /// the year in `app_config`, which may land after the thread does, and
  /// change while the chat is open (Rounds+ starts or ends): the copy is
  /// written again then, so it never stays without a clearing moment,
  /// which start-up would drop it for, and never keeps a locked message.
  void _keepCopyByLimits(String groupId) {
    void keepAgain() {
      final thread = state.thread;
      if (thread != null) unawaited(_keepCopy(thread));
    }

    ref.listen(groupLimitsProvider(groupId), (before, now) {
      if (now.value?.crewChat != before?.value?.crewChat) keepAgain();
      // Rounds+ is back and nothing is locked now: there may be messages
      // before the oldest showing again (limits-1 Part C, Builds 7).
      final wasLocked = before?.value?.crewChat.lockedBefore != null;
      if (wasLocked && now.value?.crewChat.lockedBefore == null) {
        _hasOlder = true;
      }
    });
    ref.listen(crewChatKeepDaysProvider, (before, now) {
      if (now.value != before?.value) keepAgain();
    });
  }

  /// What a crew chat's group keeps, or null for an event's chat, and
  /// while the group's limits aren't read yet.
  CrewChatKeep? get _crewKeep => switch (room) {
    EventChatRoom() => null,
    GroupChatRoom(:final groupId) =>
      ref.read(groupLimitsProvider(groupId)).value?.crewChat,
  };

  /// [thread] without the messages its group has locked: a group whose
  /// Rounds+ ended locks its crew messages over a year old, and the phone
  /// may still show some it read before (limits-1, Builds 7).
  ChatThread _unlocked(ChatThread thread) {
    final keep = _crewKeep;
    if (keep?.lockedBefore == null) return thread;
    return thread.copyWith(
      messages: [
        for (final message in thread.messages)
          if (!keep!.locks(message.sentAt)) message,
      ],
    );
  }

  /// When the server clears this chat, from what the screen has already,
  /// or null while it doesn't have it. An event's chat clears all at once,
  /// from the event and the chat's limits. A crew chat's messages clear
  /// one by one ([_crewClearsAt]).
  DateTime? _clearsAt(ChatThread thread) => switch (room) {
    EventChatRoom(:final eventId) => _eventClearsAt(eventId),
    GroupChatRoom() => _crewClearsAt(thread),
  };

  /// A crew chat's messages clear one by one, the group's keep days after
  /// each was sent (`CrewChatKeep.keepDays`; `crew_chat_keep_days` while
  /// the group's limits aren't read yet), so its copy holds nothing once
  /// its newest message has cleared: [thread]'s newest message plus those
  /// days, or for a chat with none, now plus them.
  ///
  /// A group with Rounds+ keeps every message, so its copy has no such
  /// moment, and a copy that names none is dropped at start-up. It gets
  /// now plus the year instead, however old its newest message is: the
  /// copy stays for as long as an empty chat's would, and each read
  /// online moves the moment on.
  DateTime? _crewClearsAt(ChatThread thread) {
    final year = ref.read(crewChatKeepDaysProvider).value;
    final keep = _crewKeep;
    final keepDays = keep?.keepDays ?? year;
    if (keepDays == null) return null;
    final now = ref.read(clockProvider).now();
    final from = (keep?.isKept ?? false)
        ? now
        : thread.messages.lastOrNull?.sentAt ?? now;
    return from.toUtc().add(Duration(days: keepDays));
  }

  DateTime? _eventClearsAt(String eventId) {
    final event = ref.read(eventDetailProvider(eventId)).value?.event;
    final ends = event?.endsAt;
    // Its own days (photos-2), or the fewest any chat has while they aren't
    // read: a copy may go early, never stay after the chat has cleared.
    final keepDays =
        ref
            .read(
              eventChatDaysNowProvider((groupId: event?.groupId, endsAt: ends)),
            )
            .value
            ?.keepDays ??
        ref.read(chatLimitsProvider).value?.keepDays;
    if (ends == null || keepDays == null) return null;
    return ChatClearing.momentOf(endsAt: ends, keepDays: keepDays);
  }

  /// One of this phone's messages landed: it shows in its waiting
  /// bubble's place at once, then the chat is read again.
  void _landed(ChatMessage message) {
    final thread = state.thread;
    if (message.room != room || thread == null || !ref.mounted) return;
    // In the past it lands where it isn't looking: at the newest.
    if (_past) {
      _missed = true;
      return;
    }
    if (!thread.messages.any((shown) => shown.id == message.id)) {
      final messages = [...thread.messages, message]..sort(compareChatOrder);
      state = ChatThreadState(thread: thread.copyWith(messages: messages));
    }
    unawaited(refresh());
  }

  /// The chat as the server has it now, its newest page over the older
  /// pages showing, or null when a later read has started since, whose
  /// answer wins. With [startOver] the newest page shows alone, whatever
  /// shows now, as when the past is left for it ([showNewest]).
  Future<ChatThread?> _read({bool startOver = false}) async {
    final read = ++_reads;
    final repository = ref.read(chatRepositoryProvider);
    // Until the first read lands; read before the state is set, in build.
    final opening = !_opened;
    final (page, reported, muted, readBefore) = await (
      repository.messages(room),
      repository.reportedMessageIds(),
      opening
          ? repository.summary(room).then((summary) => summary.muted)
          : Future.value(state.thread!.muted),
      _opening ??= _markOpening(repository),
    ).wait;
    if (read != _reads || !ref.mounted) return null;
    final heard = await _readCards(page);
    if (read != _reads || !ref.mounted) return null;
    // Before the first read lands, what shows is the phone's copy, if
    // anything: the server's page replaces it whole.
    final shown = (_opened || _shownIsRead) && !startOver
        ? state.thread?.messages
        : null;
    final merged = mergeNewestPage(
      shown ?? const [],
      page,
      limit: chatPageSize,
    );
    final viewerId = ref.read(currentPersonProvider)?.id;
    final reacted = heard.fold(merged, _withHeard);
    final messages = viewerId == null || _pending.isEmpty
        ? reacted
        : withPendingReactions(reacted, personId: viewerId, pending: _pending);
    if (page.length < chatPageSize) {
      _hasOlder = false;
    } else if (messages.length == page.length) {
      _hasOlder = true;
    }
    // The first read to land says whether it's muted; after it, the bell
    // as it shows, which a mute changes at once.
    final shownMuted = _opened ? state.thread?.muted : null;
    if (!_opened) {
      _opened = true;
      _firstUnreadId = readBefore.known
          ? ChatThread.firstUnread(
              messages,
              readBefore: readBefore.at,
              viewerId: viewerId,
            )
          : null;
      ref.invalidate(chatSummaryProvider(room));
    }
    _shownIsRead = true;
    return ChatThread(
      messages: messages,
      reported: reported,
      muted: shownMuted ?? muted,
      firstUnreadId: _firstUnreadId,
    );
  }

  /// Reads the cards in [page], and in the older pages showing, waiting
  /// only for the new ones (`ChatRoomCards.readWith`). Returns the
  /// reactions heard meanwhile.
  Future<List<ChatReactionChange>> _readCards(List<ChatMessage> page) async {
    final from = _heardWaiting.length;
    _waitingForCards++;
    try {
      await _cards.readWith([...page, ...?state.thread?.messages]);
      return _heardWaiting.sublist(from);
    } finally {
      if (--_waitingForCards == 0) _heardWaiting.clear();
    }
  }

  /// The opening mark: when the chat was read before, or not known when
  /// the mark didn't go through, and then the thread has no New line.
  Future<({bool known, DateTime? at})> _markOpening(
    ChatRepository repository,
  ) async {
    try {
      return (known: true, at: await repository.markRead(room));
    } on ChatFailure {
      return (known: false, at: null);
    }
  }

  Future<void> _markRead(ChatRepository repository) async {
    try {
      await repository.markRead(room);
    } on ChatFailure {
      return;
    }
  }
}
