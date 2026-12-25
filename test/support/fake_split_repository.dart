import 'dart:async';

import 'package:rounds/features/split/split_offer.dart';
import 'package:rounds/features/split/split_repository.dart';

/// The host's split offers in memory (money-1). Seed with [offers], the
/// latest ended first, as the server sends them. Not this time takes an
/// offer out and is kept in [closed]. [failure] makes every call fail with
/// it; while [hold] is set every call waits on it first. Each read is
/// counted in [reads].
class FakeSplitRepository implements SplitRepository {
  FakeSplitRepository({List<SplitOffer> offers = const []})
    : _offers = [...offers];

  final List<SplitOffer> _offers;

  /// The events whose offer was closed with Not this time, in order.
  final closed = <String>[];

  MoneyFailureKind? failure;
  Completer<void>? hold;
  int reads = 0;

  /// Puts [offer] among the open ones, as the end of its event's day does.
  void put(SplitOffer offer) => _offers.add(offer);

  /// Takes [eventId]'s offer away, as a cost added to it does.
  void costAdded(String eventId) =>
      _offers.removeWhere((offer) => offer.eventId == eventId);

  Future<void> _ready() async {
    await hold?.future;
    final kind = failure;
    if (kind != null) throw MoneyFailure(kind);
  }

  @override
  Future<List<SplitOffer>> offers() async {
    reads++;
    await _ready();
    return List.unmodifiable(_offers);
  }

  @override
  Future<void> closeOffer(String eventId) async {
    await _ready();
    closed.add(eventId);
    _offers.removeWhere((offer) => offer.eventId == eventId);
  }
}
