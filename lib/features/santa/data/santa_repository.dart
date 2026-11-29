import '../models/santa_answer.dart';
import '../models/santa_detail.dart';
import '../models/santa_pair.dart';
import '../models/wish_list.dart';

/// One event's Secret Santa: the answers, the wish lists, the host's setup
/// and the draw. Only this knows the tables and the server functions
/// behind them.
///
/// Only the event group's active members read any of it, and each reads
/// only what the access rules give them: the host alone the pairs, each
/// person their own match and wish list, and their match's list after the
/// draw.
///
/// Every method throws a `SantaFailure` (`santa_failure.dart`), read from
/// the server's code alone, so a problem means the same in every method.
abstract interface class SantaRepository {
  /// The event's Secret Santa as [personId], the signed-in person
  /// (`currentPersonProvider`), can read it.
  ///
  /// Throws notFound when the caller can't see the event, off when it has
  /// Secret Santa switched off, refused or unreachable.
  Future<SantaDetail> load(String eventId, {required String personId});

  /// Saves [personId]'s answer, given for the first time or changed. Anyone
  /// active in the group can answer, the host included, whatever their RSVP
  /// (Sprint 3 note, decision 3).
  ///
  /// Throws alreadyDrawn, refused (not in the group, someone else's
  /// answer), or unreachable.
  Future<void> answer(
    String eventId, {
    required String personId,
    required SantaAnswer answer,
  });

  /// Saves [personId]'s wish list whole: its note, trimmed, null when
  /// nothing shows, and its links. Before and after the draw.
  ///
  /// Throws badField (a note or link that breaks its rule, too long, or too
  /// many links), refused or unreachable.
  Future<void> saveWish(
    String eventId, {
    required String personId,
    required WishList wish,
  });

  /// Sets the gift limit to [dollars], whole dollars, or clears it for
  /// null. Only the host, before the draw.
  ///
  /// Throws notFound, off, alreadyDrawn, badField (negative or over the
  /// limit) or unreachable.
  Future<void> setGiftLimit(String eventId, {required int? dollars});

  /// Adds a pair who can't draw each other. Adding one already there
  /// changes nothing. Only the host, before the draw.
  ///
  /// Throws notFound, off, alreadyDrawn, notInGroup, badField (the same
  /// person twice) or unreachable.
  Future<void> addPair(String eventId, SantaPair pair);

  /// Removes a pair. Removing one that isn't there changes nothing. Only
  /// the host, before the draw.
  ///
  /// Throws notFound, off, alreadyDrawn or unreachable.
  Future<void> removePair(String eventId, SantaPair pair);

  /// Draws names on the server: everyone who said "I'm in" gets one match,
  /// every pair written or none. Only the host, once.
  ///
  /// Throws notFound, off, alreadyDrawn, tooFew, impossible or
  /// unreachable.
  Future<void> draw(String eventId);
}
