import 'dart:async';

import 'package:rounds/features/bring/data/bring_failure.dart';
import 'package:rounds/features/bring/data/bring_repository.dart';
import 'package:rounds/features/bring/models/bring_list.dart';
import 'package:rounds/features/bring/models/slot.dart';

/// One event's bring list in memory. [slots] is what the server holds;
/// a test can change it to stand for a friend's claim.
///
/// It follows the server's rules loosely: a claim on a thing a friend
/// holds is taken, and a second claim of yours is alreadyClaimed. Every
/// call made as [caller].
///
/// [nextError] makes the next change (add, claim, undo or remove) fail
/// with it, once; [loadError] makes every load fail. While [hold] is set,
/// every call waits on it first.
class FakeBringRepository implements BringRepository {
  FakeBringRepository({
    required this.caller,
    this.eventId = 'dinner',
    this.groupId = 'usuals',
    required this.hostId,
    Iterable<Slot> slots = const [],
  }) : slots = [...slots];

  final String Function() caller;
  final String eventId;
  final String groupId;
  final String hostId;
  final List<Slot> slots;

  BringProblem? nextError;
  BringProblem? loadError;
  Completer<void>? hold;

  int loads = 0;
  int adds = 0;
  int claims = 0;
  int undos = 0;
  int removes = 0;

  var _made = 0;
  var _clock = DateTime.utc(2026, 12, 1, 20);

  /// A thing on the list, as a test sets it up.
  Slot slot(
    String id,
    String label, {
    required int minute,
    String? addedBy,
    String? claimedBy,
  }) => Slot(
    id: id,
    eventId: eventId,
    label: label,
    addedBy: addedBy ?? hostId,
    createdAt: DateTime.utc(2026, 12, 1, 18, minute),
    claimedBy: claimedBy,
    claimedAt: claimedBy == null ? null : DateTime.utc(2026, 12, 1, 19),
  );

  @override
  Future<BringList> load(String eventId, {required String personId}) async {
    loads++;
    await _wait();
    if (loadError case final problem?) throw BringFailure(problem);
    return BringList.sorted(
      eventId: eventId,
      groupId: groupId,
      hostId: hostId,
      personId: personId,
      slots: slots,
    );
  }

  @override
  Future<Slot> add(String eventId, String label) async {
    adds++;
    await _change();
    final slot = Slot(
      id: 'new-${++_made}',
      eventId: eventId,
      label: label.trim(),
      addedBy: caller(),
      createdAt: _tick(),
    );
    slots.add(slot);
    return slot;
  }

  @override
  Future<Slot> claim(String slotId) async {
    claims++;
    await _change();
    final slot = _find(slotId);
    final me = caller();
    if (slot.claimedBy == me) return slot;
    if (!slot.isOpen) throw const BringFailure(BringProblem.taken);
    if (slots.any((s) => s.claimedBy == me)) {
      throw const BringFailure(BringProblem.alreadyClaimed);
    }
    return _put(slot.claimedAs(me, at: _tick()));
  }

  @override
  Future<void> undo(String slotId) async {
    undos++;
    await _change();
    final slot = _find(slotId);
    if (slot.claimedBy != caller()) {
      throw const BringFailure(BringProblem.notYours);
    }
    _put(slot.claimedAs(null));
  }

  @override
  Future<void> remove(String slotId) async {
    removes++;
    await _change();
    slots.remove(_find(slotId));
  }

  Future<void> _wait() async {
    if (hold case final hold?) await hold.future;
  }

  Future<void> _change() async {
    await _wait();
    final problem = nextError;
    nextError = null;
    if (problem != null) throw BringFailure(problem);
  }

  Slot _find(String slotId) => slots.firstWhere(
    (s) => s.id == slotId,
    orElse: () => throw const BringFailure(BringProblem.notFound),
  );

  Slot _put(Slot slot) {
    slots[slots.indexWhere((s) => s.id == slot.id)] = slot;
    return slot;
  }

  DateTime _tick() => _clock = _clock.add(const Duration(minutes: 1));
}
