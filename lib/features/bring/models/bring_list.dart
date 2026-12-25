import 'package:flutter/foundation.dart';

import 'slot.dart';

/// One event's bring list as the signed-in person reads it: what the Bring
/// list screen (MvpBring, MvpBringEmpty, MvpBringHost, MvpBringMine) and
/// the card on the event page show.
///
/// [slots] are in the order the tiles show. [BringList.sorted] puts yours
/// first, then the open ones, then the ones friends claimed, each oldest
/// first, the same for everyone, the host included (Sprint 12, decision 1).
/// The order is set when the list is read; a claim, an Undo or a removal
/// changes a tile where it is, and a new thing goes at the end, so nothing
/// jumps (Motion 20: "Tiles keep their places when you claim").
@immutable
class BringList {
  const BringList({
    required this.eventId,
    required this.groupId,
    required this.hostId,
    required this.personId,
    required this.slots,
  });

  /// The list as read from the server, put in the tiles' order.
  factory BringList.sorted({
    required String eventId,
    required String? groupId,
    required String hostId,
    required String personId,
    required Iterable<Slot> slots,
  }) {
    int rank(Slot s) => s.claimedBy == personId
        ? 0
        : s.isOpen
        ? 1
        : 2;
    final sorted = [...slots]
      ..sort((a, b) {
        final byRank = rank(a).compareTo(rank(b));
        if (byRank != 0) return byRank;
        final byAge = a.createdAt.compareTo(b.createdAt);
        return byAge != 0 ? byAge : a.id.compareTo(b.id);
      });
    return BringList(
      eventId: eventId,
      groupId: groupId,
      hostId: hostId,
      personId: personId,
      slots: List.unmodifiable(sorted),
    );
  }

  final String eventId;

  /// The event's group: whose faces the tiles show (`crewGroupProvider`);
  /// null for a one-off, whose people show (`eventCrewOf`, Sprint 17).
  final String? groupId;

  /// The event's host, who can remove anything.
  final String hostId;

  /// Whom this was read for: the signed-in person.
  final String personId;
  final List<Slot> slots;

  bool get isEmpty => slots.isEmpty;
  bool get isHost => personId == hostId;

  /// The thing you're bringing, or null.
  Slot? get mine {
    for (final slot in slots) {
      if (slot.claimedBy == personId) return slot;
    }
    return null;
  }

  /// How many are claimed, of [total]: "4 of 6 claimed".
  int get claimed => slots.where((s) => !s.isOpen).length;
  int get total => slots.length;

  /// Whether you can claim an open thing: you haven't claimed one yet.
  bool get canClaim => mine == null;

  /// Whether [slot] shows its ×: the host can remove anything; whoever
  /// added it can take it back until a friend claims it.
  bool canRemove(Slot slot) =>
      isHost ||
      (slot.addedBy == personId && (slot.isOpen || slot.claimedBy == personId));

  /// This list with [slot] changed where it is, or added at the end.
  BringList withSlot(Slot slot) {
    final at = slots.indexWhere((s) => s.id == slot.id);
    return _with(
      at < 0
          ? [...slots, slot]
          : [for (final s in slots) s.id == slot.id ? slot : s],
    );
  }

  /// This list with [slot] put back at [index], where it was before a
  /// removal that didn't save.
  BringList restoring(Slot slot, int index) {
    final next = [
      for (final s in slots)
        if (s.id != slot.id) s,
    ];
    next.insert(index.clamp(0, next.length), slot);
    return _with(next);
  }

  /// This list, read again, with the tiles still in [shown]'s order: each
  /// thing where it was, those gone dropped, new ones at the end in this
  /// list's order. What a claim a friend won shows, so nothing jumps.
  BringList inPlaceOf(BringList shown) {
    final fresh = {for (final s in slots) s.id: s};
    final kept = [for (final s in shown.slots) ?fresh.remove(s.id)];
    return _with([...kept, ...slots.where((s) => fresh.containsKey(s.id))]);
  }

  /// This list without the thing whose id is [slotId].
  BringList without(String slotId) => _with([
    for (final s in slots)
      if (s.id != slotId) s,
  ]);

  BringList _with(List<Slot> next) => BringList(
    eventId: eventId,
    groupId: groupId,
    hostId: hostId,
    personId: personId,
    slots: List.unmodifiable(next),
  );

  @override
  bool operator ==(Object other) =>
      other is BringList &&
      other.eventId == eventId &&
      other.groupId == groupId &&
      other.hostId == hostId &&
      other.personId == personId &&
      listEquals(other.slots, slots);

  @override
  int get hashCode =>
      Object.hash(eventId, groupId, hostId, personId, Object.hashAll(slots));
}
