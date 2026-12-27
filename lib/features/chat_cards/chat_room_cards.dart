import 'dart:async';
import 'dart:math' as math;

import 'package:flutter/foundation.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../core/theme/theme.dart';
import '../chat/chat_message.dart';
import '../photos/data/photo_reads.dart';
import 'chat_card_event.dart';
import 'chat_cards_providers.dart';
import 'kept_host_rows.dart';

/// What an open chat keeps of one event's card: the card, or null when
/// there is none to show, since the reader can't see the event or its
/// first read failed, and its grey line shows instead.
typedef KeptChatCard = ({ChatCardEvent? card});

/// The events the cards in [messages] are of, each once, in order: an
/// event or a date poll made in the chat (Chat piece 5), and the event a
/// headcount became.
Set<String> chatCardIdsIn(Iterable<ChatMessage> messages) => {
  for (final message in messages)
    if (message.line case ChatLineMade(
      made: ChatMade.event || ChatMade.poll,
      :final madeId,
    ))
      madeId
    else if (message.card case ChatEventCard(:final eventId))
      eventId,
};

/// The cards of one open chat, by event id (Chat piece 7, Builds 2, 3 and
/// 7): read with the messages they are in ([readWith]), a page's cards in
/// as few calls as `chat_card_events` allows, and kept for as long as the
/// chat is open, so a card scrolled away and back is already drawn. An
/// event with no entry is still being read. The open chat holds it
/// (`ChatThreadController`); closing the chat lets it go, so nothing
/// carries to another chat or another account.
///
/// Each card on screen hears its own changes and reads itself again
/// ([readAgain], `ChatCardController`). Whichever read started last wins.
/// The reader's own answer or vote shows at once ([showOwn]) and holds its
/// card meanwhile, so no read undoes it ([hold], [letGo]).
class ChatRoomCards extends Notifier<Map<String, KeptChatCard>> {
  ChatRoomCards(this.room);

  /// The chat whose cards they are.
  final ChatRoom room;

  /// The most events one read takes (`chat_card_events`, RD080).
  static const _mostAtOnce = 50;

  /// Each card's first wait: over once it is read, or once the quiet wait
  /// is, whichever comes first.
  final _firstWaits = <String, Future<void>>{};
  final _quiets = <_QuietWait>{};

  /// How many reads have started, and the last one each card shows. An
  /// earlier read that comes back late is left out.
  int _reads = 0;
  final _shownRead = <String, int>{};

  /// The cards holding the reader's own change, by how many are on their
  /// way.
  final _held = <String, int>{};

  late final _hostRows = KeptHostRows(ref);

  /// The first read of the event's photos, for a card about them.
  Future<void>? _photosWait;

  @override
  Map<String, KeptChatCard> build() {
    ref.onDispose(() {
      for (final quiet in _quiets) {
        quiet.end();
      }
    });
    return const {};
  }

  /// Reads the cards in [messages], the new ones first. Completes once
  /// every new one is read, or `LoadingTiming.quietFor` after its read
  /// started: until then the messages wait to show. Those read before are
  /// read again behind it, and nothing waits for them. It never fails.
  ///
  /// A card about the event's photos (`ChatPhotoCard`, photos-2) waits the
  /// same way for their first read, so it comes in as the count it is.
  Future<void> readWith(Iterable<ChatMessage> messages) async {
    final ids = chatCardIdsIn(messages);
    final fresh = [
      for (final id in ids)
        if (!_firstWaits.containsKey(id)) id,
    ];
    final again = [
      for (final id in ids)
        if (state.containsKey(id)) id,
    ];
    final all = [...fresh, ...again];
    for (var from = 0; from < all.length; from += _mostAtOnce) {
      final call = all.sublist(from, math.min(from + _mostAtOnce, all.length));
      final first = [
        for (final id in call)
          if (!_firstWaits.containsKey(id)) id,
      ];
      if (first.isEmpty) {
        unawaited(_read(call));
        continue;
      }
      final wait = _readFirst(call, first);
      for (final id in first) {
        _firstWaits[id] = wait;
      }
    }
    await Future.wait([
      for (final id in ids) ?_firstWaits[id],
      ?_photosFor(messages),
    ]);
  }

  /// The wait for the event's photos, when a card in [messages] is about
  /// them; null when none is.
  Future<void>? _photosFor(Iterable<ChatMessage> messages) {
    final eventId = room.eventId;
    if (eventId == null) return null;
    if (!messages.any((message) => message.card is ChatPhotoCard)) return null;
    return _photosWait ??= _readPhotos(eventId);
  }

  /// Done once they are read or couldn't be, or once the quiet wait is
  /// over. They are kept read for as long as the chat is open.
  Future<void> _readPhotos(String eventId) async {
    final quiet = _QuietWait();
    _quiets.add(quiet);
    ref.listen(eventPhotosProvider(eventId), (_, now) {
      if (now.hasValue || now.hasError) quiet.end();
    }, fireImmediately: true);
    await quiet.over;
    _quiets.remove(quiet);
  }

  /// Reads one card again: a change to it was heard. What shows stays if
  /// it can't be read.
  Future<void> readAgain(String eventId) => _read([eventId]);

  /// Shows the reader's own answer or vote on a card at once.
  void showOwn(ChatCardEvent card) =>
      state = {...state, card.eventId: (card: card)};

  /// Keeps what the card shows while the reader's change is on its way.
  void hold(String eventId) => _held[eventId] = (_held[eventId] ?? 0) + 1;

  /// The change landed, or didn't: the next read shows again, but none
  /// that started before now.
  void letGo(String eventId) {
    final left = (_held[eventId] ?? 0) - 1;
    if (left > 0) {
      _held[eventId] = left;
      return;
    }
    _held.remove(eventId);
    _shownRead[eventId] = ++_reads;
  }

  /// Reads [call], with [first] in it for the first time: done once they
  /// are read, or once the quiet wait is over. A failed read holds its
  /// skeletons for that wait, then lets the grey lines show.
  Future<void> _readFirst(List<String> call, List<String> first) async {
    final quiet = _QuietWait();
    _quiets.add(quiet);
    Future<void> read() async {
      final landed = await _read(call);
      if (!landed) await quiet.over;
      if (!ref.mounted) return;
      if (landed) return _hostRows.read(first);
      _noCard(first);
    }

    await Future.any([read(), quiet.over]);
    // A read still out after the quiet wait needs no timer: it is over.
    quiet.end();
    _quiets.remove(quiet);
  }

  /// Reads [ids] in one call. False when they couldn't be read.
  Future<bool> _read(List<String> ids) async {
    final read = ++_reads;
    final List<ChatCardEvent> rows;
    try {
      rows = await ref
          .read(chatCardsRepositoryProvider)
          .cardEvents(ids)
          .timeout(LoadingTiming.giveUpAfter);
    } on Exception {
      // Out of reach, refused or given up on.
      return false;
    }
    if (!ref.mounted) return true;
    final cards = {for (final row in rows) row.eventId: row};
    final next = {...state};
    for (final id in ids) {
      if (_held.containsKey(id) || read < (_shownRead[id] ?? 0)) continue;
      _shownRead[id] = read;
      next[id] = (card: cards[id]);
    }
    if (!mapEquals(next, state)) state = next;
    _hostRows.keep([for (final id in ids) ?next[id]?.card]);
    return true;
  }

  /// [ids] couldn't be read: the ones with nothing yet show no card.
  void _noCard(List<String> ids) {
    state = {for (final id in ids) id: (card: null), ...state};
  }
}

/// `LoadingTiming.quietFor`, ended early when nothing waits on it any more.
class _QuietWait {
  _QuietWait() {
    _timer = Timer(LoadingTiming.quietFor, end);
  }

  late final Timer _timer;
  final _over = Completer<void>();

  Future<void> get over => _over.future;

  void end() {
    _timer.cancel();
    if (!_over.isCompleted) _over.complete();
  }
}
