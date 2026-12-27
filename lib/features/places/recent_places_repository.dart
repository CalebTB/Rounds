import 'recent_place.dart';

/// The places the group's events were at. Only this knows the table
/// behind them.
abstract interface class RecentPlacesRepository {
  /// The place of each of the group's [limit] newest events that has one,
  /// newest event first: an event the caller can see, so never another
  /// group's and never a circle's they aren't in, and not a cancelled one.
  /// The same place comes once for each event at it (`onePerPlace`).
  ///
  /// A group the caller can't see, or isn't signed in to see, reads as
  /// having none.
  ///
  /// Throws a [PlacesFailure] when the server can't be reached or answers
  /// with an error.
  Future<List<RecentPlace>> used(String groupId, {required int limit});
}

/// The group's places couldn't be read.
class PlacesFailure implements Exception {
  const PlacesFailure();

  @override
  String toString() => 'PlacesFailure';
}
