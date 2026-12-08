import 'circle.dart';

/// A group's circles. Only this knows the tables and the server functions
/// behind them (Sprint 16.5).
abstract interface class CirclesRepository {
  /// The caller's circles in [groupId] that aren't deleted, oldest first.
  /// Circles the caller isn't in never come back.
  ///
  /// Throws a [CircleFailure]: notAMember or unreachable.
  Future<List<Circle>> groupCircles(String groupId);

  /// Starts a circle in [groupId] called [name] with [personIds], and
  /// returns its id. The caller is added and becomes its creator. The rest
  /// of the group isn't told. The server trims the name.
  ///
  /// Throws a [CircleFailure]: notAMember, needsPeople, memberGone,
  /// nameRefused or unreachable.
  Future<String> create({
    required String groupId,
    required String name,
    required List<String> personIds,
  });

  /// Replaces the circle's name and who's in. Creator only; the creator
  /// stays in. Someone taken out loses its events.
  ///
  /// Throws a [CircleFailure]: circleNotFound, notCreator, needsPeople,
  /// memberGone, nameRefused or unreachable.
  Future<void> update({
    required String circleId,
    required String name,
    required List<String> personIds,
  });

  /// Deletes the circle. Creator only. Its events stay, seen only by the
  /// people who were in it.
  ///
  /// Throws a [CircleFailure]: circleNotFound, notCreator or unreachable.
  Future<void> delete(String circleId);
}
