import 'dart:async';

import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/theme/theme.dart';
import '../data/bring_failure.dart';
import '../data/bring_repository.dart';
import '../models/bring_list.dart';
import '../models/slot.dart';
import 'bring_providers.dart';

/// The bring list as the screen and the card show it, by the event's id,
/// while it differs from the last read: claims, Undos and removals still
/// saving, things just added, and friends' claims read again after a claim
/// they won. Null while they show `bringListProvider`'s list as it is.
final bringControllerProvider = NotifierProvider.autoDispose
    .family<BringController, BringList?, String>(BringController.new);

/// The event's bring list as the screen and the card show it, by the
/// event's id: `bringListProvider`'s, with [bringControllerProvider]'s
/// changes in place.
final shownBringListProvider = Provider.autoDispose
    .family<AsyncValue<BringList>, String>((ref, eventId) {
      final read = ref.watch(bringListProvider(eventId));
      final shown = ref.watch(bringControllerProvider(eventId));
      return shown == null ? read : AsyncData(shown);
    });

/// Claims, Undo, adds and removes on [eventId]'s bring list, and its pull
/// down.
///
/// A claim, an Undo and a removal show at once and save behind (Motion
/// 20: "It moves the moment you tap and saves behind it"); a new thing
/// shows once it saved. Each returns null when it saved, or the problem to
/// word. Tiles keep their places until a pull down puts the list back in
/// order (`BringList.sorted`).
///
/// When the server says the list on screen is out of date (a friend
/// claimed it first, you already claim another, it was removed, the event
/// was cancelled or the list switched off), the list is read again with
/// the tiles where they were (`BringList.inPlaceOf`), so a thing a friend
/// won takes their name. Any other problem puts the tile back as it was. A
/// change that runs past `LoadingTiming.giveUpAfter` is unreachable.
class BringController extends Notifier<BringList?> {
  BringController(this.eventId);

  final String eventId;

  @override
  BringList? build() => null;

  BringList? get _shown => state ?? ref.read(bringListProvider(eventId)).value;

  /// Reads the list again and puts it back in order: the pull down. Throws
  /// a `BringFailure` when it fails, while the list on screen stays.
  Future<BringList> refresh() async {
    final list = await ref.refresh(bringListProvider(eventId).future);
    state = null;
    return list;
  }

  /// Reads the list again behind what shows, for a page opened from
  /// somewhere that has held it a while (a grey line in the event's chat):
  /// tiles keep their places, and a claim made meanwhile stays. When it
  /// can't be read, what shows stays.
  Future<void> catchUp() async {
    final stay = ref.keepAlive();
    final before = state;
    final shown = _shown;
    try {
      final fresh = await ref.refresh(bringListProvider(eventId).future);
      if (identical(state, before)) {
        state = shown == null ? null : fresh.inPlaceOf(shown);
      }
    } on BringFailure {
      // The list says so itself, when it has nothing to show.
    } finally {
      stay.close();
    }
  }

  /// Claims [slotId] for the signed-in person.
  Future<BringProblem?> claim(String slotId) {
    final list = _shown;
    final slot = _find(list, slotId);
    if (list == null || slot == null) {
      return Future.value(BringProblem.notFound);
    }
    return _change(
      before: slot,
      shown: list.withSlot(slot.claimedAs(list.personId)),
      send: (bring) => bring.claim(slotId),
    );
  }

  /// Gives back the signed-in person's claim on [slotId].
  Future<BringProblem?> undo(String slotId) {
    final list = _shown;
    final slot = _find(list, slotId);
    if (list == null || slot == null) {
      return Future.value(BringProblem.notFound);
    }
    return _change(
      before: slot,
      shown: list.withSlot(slot.claimedAs(null)),
      send: (bring) async {
        await bring.undo(slotId);
        return null;
      },
    );
  }

  /// Takes [slotId] off the list.
  Future<BringProblem?> remove(String slotId) {
    final list = _shown;
    final slot = _find(list, slotId);
    if (list == null || slot == null) {
      return Future.value(BringProblem.notFound);
    }
    return _change(
      before: slot,
      index: list.slots.indexOf(slot),
      shown: list.without(slotId),
      send: (bring) async {
        await bring.remove(slotId);
        return null;
      },
    );
  }

  /// Puts [label] on the list, at the end, once it saved.
  Future<BringProblem?> add(String label) async {
    final bring = ref.read(bringRepositoryProvider);
    final stay = ref.keepAlive();
    try {
      final saved = await bring
          .add(eventId, label)
          .timeout(LoadingTiming.giveUpAfter);
      final list = _shown;
      if (list != null) state = list.withSlot(saved);
      return null;
    } on BringFailure catch (failure) {
      if (_outOfDate.contains(failure.problem)) await _readAgain(bring);
      return failure.problem;
    } on TimeoutException {
      return BringProblem.unreachable;
    } finally {
      stay.close();
    }
  }

  Future<BringProblem?> _change({
    required Slot before,
    required BringList shown,
    required Future<Slot?> Function(BringRepository bring) send,
    int? index,
  }) async {
    final bring = ref.read(bringRepositoryProvider);
    // The change and what follows it finish, even if the screen goes.
    final stay = ref.keepAlive();
    state = shown;
    try {
      final saved = await send(bring).timeout(LoadingTiming.giveUpAfter);
      final list = _shown;
      if (saved != null && list != null) state = list.withSlot(saved);
      return null;
    } on BringFailure catch (failure) {
      if (!_outOfDate.contains(failure.problem) || !await _readAgain(bring)) {
        _putBack(before, index);
      }
      return failure.problem;
    } on TimeoutException {
      _putBack(before, index);
      return BringProblem.unreachable;
    } finally {
      stay.close();
    }
  }

  /// Reads the list again with the tiles where they are. False when it
  /// couldn't be read.
  Future<bool> _readAgain(BringRepository bring) async {
    final shown = _shown;
    if (shown == null) return false;
    try {
      final fresh = await bring
          .load(eventId, personId: shown.personId)
          .timeout(LoadingTiming.giveUpAfter);
      state = fresh.inPlaceOf(_shown ?? shown);
      return true;
    } on BringFailure {
      return false;
    } on TimeoutException {
      return false;
    }
  }

  void _putBack(Slot before, int? index) {
    final list = _shown;
    if (list == null) return;
    state = index == null
        ? list.withSlot(before)
        : list.restoring(before, index);
  }

  static Slot? _find(BringList? list, String slotId) {
    if (list == null) return null;
    for (final slot in list.slots) {
      if (slot.id == slotId) return slot;
    }
    return null;
  }

  /// The problems that say the list on screen is out of date.
  static const _outOfDate = {
    BringProblem.taken,
    BringProblem.alreadyClaimed,
    BringProblem.notYours,
    BringProblem.notFound,
    BringProblem.cancelled,
    BringProblem.off,
    BringProblem.tooMany,
  };
}
