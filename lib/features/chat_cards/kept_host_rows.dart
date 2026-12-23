import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../core/auth/auth_providers.dart';
import '../../core/clock/clock_provider.dart';
import '../../core/clock/phone_today.dart';
import '../../core/clock/time_zone_provider.dart';
import '../chat_suggest/card_waiting_providers.dart';
import 'chat_card_event.dart';
import 'host_row.dart';

/// Who hasn't answered, for the cards of an open chat that the reader
/// hosts (`HostRow`, Chat piece 6): read as soon as the card is, and kept
/// while the chat is open (Chat piece 7), so the row is there with its
/// card rather than pushing the chat up after it, and again when the card
/// is scrolled back to.
class KeptHostRows {
  KeptHostRows(this._ref);

  final Ref _ref;

  final _kept =
      <String, ({CardWaitingKey key, ProviderSubscription<Object?> hold})>{};

  /// Reads the row for each of [cards] that shows one, and lets the last
  /// read go once the card's count of answers has changed.
  void keep(Iterable<ChatCardEvent> cards) {
    final viewerId = _ref.read(currentPersonProvider)?.id;
    final clock = _ref.read(clockProvider);
    final now = clock.now();
    final today = PhoneToday.of(clock, _ref.read(phoneTimeZoneProvider));
    for (final card in cards) {
      final before = _kept[card.eventId];
      if (!HostRow.canShow(card, viewerId, now: now, today: today)) {
        _kept.remove(card.eventId)?.hold.close();
        continue;
      }
      final key = (card.eventId, card.answered, card.asked);
      if (before?.key == key) continue;
      _kept[card.eventId] = (
        key: key,
        hold: _ref.listen(cardWaitingProvider(key), (_, _) {}),
      );
      before?.hold.close();
    }
  }

  /// Completes once the rows on the cards of [eventIds] are read, or
  /// can't be: then the card shows with no row, as `HostRow` does.
  Future<void> read(Iterable<String> eventIds) => Future.wait([
    for (final id in eventIds)
      if (_kept[id] case (:final key, hold: _))
        _ref
            .read(cardWaitingProvider(key).future)
            .then((_) {}, onError: (_) {}),
  ]);
}
