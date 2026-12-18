/// Where the tour's offer stands for one person on this phone (tour-1,
/// Builds 1).
enum TourOfferState {
  /// Nothing stored: the offer isn't owed.
  none,

  /// Owed: a first group was started or joined on this phone.
  due,

  /// Shown, turned down or played: never offered again.
  done,
}

/// Remembers, per person on this phone, whether the tour's offer is due
/// (tour-1, Builds 1 and Decided 4). No server table. Part A fills it with
/// the phone's preferences (`tour_offer.<personId>`).
abstract interface class TourMemory {
  /// Where the offer stands for [personId].
  Future<TourOfferState> state(String personId);

  /// Owes [personId] the offer, unless something is already stored for
  /// them.
  Future<void> markDue(String personId);

  /// Never offers [personId] the tour again.
  Future<void> markDone(String personId);

  /// Forgets [personId], on sign-out and account deletion.
  Future<void> forget(String personId);
}

/// Remembers in memory only, for as long as the app runs: what an app
/// started without `main.dart`, as every test is, uses.
class MemoryTourMemory implements TourMemory {
  final _states = <String, TourOfferState>{};

  @override
  Future<TourOfferState> state(String personId) async =>
      _states[personId] ?? TourOfferState.none;

  @override
  Future<void> markDue(String personId) async =>
      _states.putIfAbsent(personId, () => TourOfferState.due);

  @override
  Future<void> markDone(String personId) async =>
      _states[personId] = TourOfferState.done;

  @override
  Future<void> forget(String personId) async => _states.remove(personId);
}
