import '../models/bring_list.dart';
import '../models/slot.dart';

/// One event's bring list: the `slots` table and the server functions
/// `add_slot`, `claim_slot`, `unclaim_slot` and `remove_slot`. Only this
/// knows them.
///
/// Only the event group's active members read the list. Every change goes
/// through a server function; the app writes no row itself.
///
/// Every method throws a `BringFailure` (`bring_failure.dart`), read from
/// the server's code alone, so a problem means the same in every method.
abstract interface class BringRepository {
  /// The event's list as [personId], the signed-in person
  /// (`currentPersonProvider`), reads it, in the tiles' order
  /// (`BringList.sorted`).
  ///
  /// Throws notFound when the caller can't see the event, refused or
  /// unreachable.
  Future<BringList> load(String eventId, {required String personId});

  /// Puts [label] on the list, trimmed. Anyone in the group.
  ///
  /// Throws off, cancelled, badLabel, tooMany, notFound or unreachable.
  Future<Slot> add(String eventId, String label);

  /// Claims the thing for the caller. Claiming the one you already hold
  /// changes nothing, so a retry is safe.
  ///
  /// Throws taken, alreadyClaimed, off, cancelled, notFound or
  /// unreachable.
  Future<Slot> claim(String slotId);

  /// Gives back the caller's claim.
  ///
  /// Throws notYours, cancelled, notFound or unreachable.
  Future<void> undo(String slotId);

  /// Takes the thing off the list: the host any, whoever added it while
  /// no friend claims it. The host removing a friend's claim tells that
  /// friend (`slot_removed`).
  ///
  /// Throws notYours, cancelled, notFound or unreachable.
  Future<void> remove(String slotId);
}
