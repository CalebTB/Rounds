import 'dart:async';

import 'package:flutter/foundation.dart';

import '../../core/clock/clock.dart';
import '../../core/theme/place_amounts.dart';
import 'places_memory.dart';
import 'recent_place.dart';

/// The recent places one opening of the Where sheet shows, and taking one
/// off the list (V2Where, V2WhereRemoved, Motion 79).
///
/// The sheet hands it the places as they are read ([take]). Once the
/// person has started, by tapping a field or removing a place, the list
/// [hold]s: a later read no longer changes it under their finger.
///
/// [remove] takes a place off at once, here and on the phone
/// (`PlacesMemory`), and offers Undo for `PlaceAmounts.undoFor`. Nothing
/// steps up into its room while the sheet is open. [undo] puts the last
/// one removed back where it was.
class RecentPlacesList extends ChangeNotifier {
  RecentPlacesList({
    required PlacesMemory memory,
    required Clock clock,
    required String? personId,
    required String groupId,
  }) : _memory = memory,
       _clock = clock,
       _personId = personId,
       _groupId = groupId;

  final PlacesMemory _memory;
  final Clock _clock;
  final String? _personId;
  final String _groupId;

  List<RecentPlace> _places = const [];
  final _off = <String>{};
  bool _read = false;
  bool _held = false;
  RecentPlace? _undoable;
  Timer? _undoEnds;

  /// The phone's copy is written one change after another, so an Undo
  /// right after a remove can't be overtaken by it.
  Future<void> _written = Future.value();

  void _write(Future<void> Function() change) =>
      _written = _written.then((_) => change());

  /// Whether the places have been read at least once.
  bool get isRead => _read;

  /// The places to show, most recently used first.
  List<RecentPlace> get shown => [
    for (final place in _places)
      if (!_off.contains(place.key)) place,
  ];

  /// Those of [shown] that match what is typed (`RecentPlace.matches`).
  List<RecentPlace> matching(String typed) => [
    for (final place in shown)
      if (place.matches(typed)) place,
  ];

  /// Whether Undo shows: a place was removed in the last few seconds.
  bool get canUndo => _undoable != null;

  /// The places as read. Ignored once the list holds.
  void take(List<RecentPlace> places) {
    if (_held) return;
    _read = true;
    if (listEquals(places, _places)) return;
    _places = places;
    notifyListeners();
  }

  /// From now on the list is what it is: the person has started.
  void hold() => _held = true;

  /// Takes [place] off the list, with Undo for a few seconds. A second
  /// one removed meanwhile becomes the one Undo brings back.
  void remove(RecentPlace place) {
    final personId = _personId;
    if (personId == null || !_off.add(place.key)) return;
    hold();
    _undoable = place;
    _undoEnds?.cancel();
    _undoEnds = Timer(PlaceAmounts.undoFor, () {
      _undoable = null;
      notifyListeners();
    });
    notifyListeners();
    // Never before its newest use, whatever the phone's clock says, so it
    // stays off until an event is made at it after this.
    final now = _clock.now();
    final at = now.isAfter(place.usedAt) ? now : place.usedAt;
    _write(() => _memory.remove(personId, _groupId, place.key, at));
  }

  /// Puts the place Undo is for back where it was.
  void undo() {
    final personId = _personId;
    final place = _undoable;
    if (personId == null || place == null) return;
    _undoEnds?.cancel();
    _undoable = null;
    _off.remove(place.key);
    notifyListeners();
    _write(() => _memory.restore(personId, _groupId, place.key));
  }

  @override
  void dispose() {
    _undoEnds?.cancel();
    super.dispose();
  }
}
