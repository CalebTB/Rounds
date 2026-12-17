import 'package:flutter/widgets.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../core/after_home/after_home_show.dart';
import '../../core/auth/auth_providers.dart';
import '../../core/setup/setup_gate.dart';
import 'memory/tour_offer_rule.dart';
import 'tour_memory.dart';
import 'tour_offer.dart';
import 'tour_providers.dart';
import 'tour_stop.dart';

/// The tour's offer, as a show of the after-Home gate (tour-1, Builds 4),
/// ahead of What's new: if both are due on one open, the offer shows and
/// What's new waits for the next plain open.
///
/// Due by `tourOfferDue`, read when the gate asks, for whoever is signed
/// in then and their selected group. Shown, it marks the offer done the
/// moment it appears (Decided 5), so a crash or a quick close never
/// brings it back, then opens it through the gate's door: rising after
/// setup, already there at a cold start.
class TourOfferShow implements AfterHomeShow {
  const TourOfferShow({
    required bool on,
    required TourMemory memory,
    required TourOfferOpener opener,
    required List<TourStop> stops,
    required TourRead read,
  }) : _on = on,
       _memory = memory,
       _opener = opener,
       _stops = stops,
       _read = read;

  /// Its place in the gate's line, ahead of What's new's 20.
  static const place = 10;

  final bool _on;
  final TourMemory _memory;
  final TourOfferOpener _opener;
  final List<TourStop> _stops;
  final TourRead _read;

  @override
  int get order => place;

  String? get _personId => _read(currentPersonProvider)?.id;

  @override
  Future<bool> isDue() async {
    final personId = _personId;
    if (!_on || personId == null) return false;
    return tourOfferDue(
      on: _on,
      state: await _memory.state(personId),
      inGroup:
          _read(currentGroupIdProvider) != null &&
          _read(currentOneOffIdProvider) == null,
      stopsThatShow: stopsThatShow(_stops, _read).length,
    );
  }

  @override
  Future<void> show(BuildContext context, AfterHomeDoor door) async {
    final personId = _personId;
    if (personId != null) await _memory.markDone(personId);
    if (!context.mounted) return;
    await _opener.open(context, door);
  }
}

/// The tour's offer as a show of the after-Home gate.
final tourOfferShowProvider = Provider<AfterHomeShow>(
  (ref) => TourOfferShow(
    on: ref.watch(tourOfferOnProvider),
    memory: ref.watch(tourMemoryProvider),
    opener: ref.watch(tourOfferOpenerProvider),
    stops: ref.watch(tourStopsProvider),
    read: ref.read,
  ),
);
