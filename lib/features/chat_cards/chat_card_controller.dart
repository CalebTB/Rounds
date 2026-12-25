import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../core/auth/auth_providers.dart';
import '../../core/setup/setup_gate.dart';
import '../../core/theme/theme.dart';
import '../events/events_failure.dart';
import '../events/events_providers.dart';
import '../events/rsvp_response.dart';
import '../poll/poll_providers.dart';
import 'chat_card_edits.dart';
import 'chat_card_event.dart';
import 'chat_cards_providers.dart';
import 'chat_room_cards.dart';

/// One event's card in a chat, while it is on screen (Chat piece 5,
/// Builds 1 to 4 and 6): the card the open chat keeps for it, read with the
/// chat's messages (`ChatRoomCards`, Chat piece 7), then read again each
/// time Realtime says an answer, a vote or the event's own chat changed, so
/// a friend's answer lands live (Motion 42) and a cancel or a picked day
/// follows. Scrolled away it stops listening; scrolled back it shows what
/// the chat kept, with no read.
///
/// Your own answer or vote shows at once ([answer], [vote]) and is sent
/// through the event page's own repositories, so the same rules and
/// pushes apply. While it is on its way a read can't undo it; once it
/// lands the card reads again, and so do the event page and the lists
/// that show your answer. If it didn't go through, the card goes back as
/// it was and the problem is returned for the card to say.
class ChatCardController extends Notifier<KeptChatCard?> {
  ChatCardController(this.key);

  final ChatCardKey key;

  String get eventId => key.eventId;

  /// The open chat's cards, this one among them.
  ChatRoomCards get _cards =>
      ref.read(chatRoomCardsProvider(key.room).notifier);

  /// Answers and votes still on their way.
  int _sending = 0;

  /// A read on its way, and whether another change came meanwhile.
  bool _reading = false;
  bool _readAfter = false;

  /// The live changes heard now, and the days they name.
  StreamSubscription<void>? _heard;
  List<String> _heardDays = const [];

  @override
  KeptChatCard? build() {
    ref.onDispose(() {
      unawaited(_heard?.cancel());
      _heard = null;
    });
    final kept = chatRoomCardsProvider(
      key.room,
    ).select((cards) => cards[eventId]);
    ref.listen(kept, (_, card) {
      state = card;
      _listen(card);
    });
    final card = ref.read(kept);
    _listen(card);
    return card;
  }

  /// Hears the event's changes once its first read is over, and its days'
  /// votes while it is a date poll. Listens again when the days change, as
  /// once its day is picked.
  void _listen(KeptChatCard? kept) {
    if (kept == null) return;
    final days = [
      for (final day in kept.card?.days ?? const <ChatCardDay>[]) day.optionId,
    ];
    if (_heard != null && listEquals(days, _heardDays)) return;
    unawaited(_heard?.cancel());
    _heardDays = days;
    _heard = ref
        .read(chatCardsRepositoryProvider)
        .changes(eventId, optionIds: days)
        .listen((_) => unawaited(readAgain()));
  }

  /// Reads it again, keeping what shows if that fails. Not while your own
  /// answer or vote is on its way: that read comes once it lands.
  Future<void> readAgain() async {
    if (_sending > 0) return;
    if (_reading) {
      _readAfter = true;
      return;
    }
    _reading = true;
    try {
      do {
        _readAfter = false;
        await _cards.readAgain(eventId);
      } while (_readAfter && ref.mounted && _sending == 0);
    } finally {
      _reading = false;
    }
  }

  /// Your answer to the event: Going, Maybe or Can't go. Null once it
  /// went through, or when there is nothing to change.
  Future<EventsProblem?> answer(RsvpResponse response) {
    final shown = state?.card;
    final me = ref.read(currentPersonProvider)?.id;
    if (shown == null ||
        me == null ||
        shown.state != ChatCardState.open ||
        shown.myAnswer == response) {
      return Future.value();
    }
    _cards.showOwn(shown.withAnswer(me, response));
    final events = ref.read(eventsRepositoryProvider);
    return _send(
      () => events.answer(eventId, personId: me, response: response),
      undo: shown,
    );
  }

  /// Your vote on one of a date poll's days: [available] true for Can,
  /// false for Can't.
  Future<EventsProblem?> vote(String optionId, {required bool available}) {
    final shown = state?.card;
    final day = shown?.days?.where((each) => each.optionId == optionId);
    if (shown == null ||
        shown.state != ChatCardState.polling ||
        day == null ||
        day.isEmpty ||
        day.first.mine == available) {
      return Future.value();
    }
    _cards.showOwn(shown.withVote(optionId, available: available));
    final polls = ref.read(pollsRepositoryProvider);
    return _send(() => polls.vote(optionId, available: available), undo: shown);
  }

  Future<EventsProblem?> _send(
    Future<void> Function() call, {
    required ChatCardEvent undo,
  }) async {
    final groupId = ref.read(currentGroupIdProvider);
    // The save and what follows it finish, even if the card scrolls away.
    final stay = ref.keepAlive();
    final cards = _cards..hold(eventId);
    _sending++;
    EventsProblem? problem;
    try {
      await call().timeout(LoadingTiming.giveUpAfter);
    } on EventsFailure catch (failure) {
      problem = failure.problem;
    } on Exception {
      // Out of reach, or given up on: TimeoutException is one too.
      problem = EventsProblem.unreachable;
    } finally {
      _sending--;
      cards.letGo(eventId);
    }
    try {
      if (!ref.mounted) return problem;
      if (problem != null && _sending == 0) cards.showOwn(undo);
      if (problem == null) {
        // The event page and the lists that show your answer read again.
        ref.invalidate(eventDetailProvider(eventId));
        if (groupId != null) ref.invalidate(upcomingEventsProvider(groupId));
      }
      await readAgain();
      return problem;
    } finally {
      stay.close();
    }
  }
}
