import 'saved_plans.dart';

/// Where Home's saved plans are kept on the phone, one copy per person
/// (Sprint 15): read at start and when Home can't load, written each time
/// Home loads, and cleared at sign-out and Delete account.
abstract interface class SavedPlansStore {
  /// [personId]'s saved plans, or null when there are none or they can't
  /// be read.
  Future<SavedPlans?> read(String personId);

  /// Keeps [plans] for their person, in place of any before.
  Future<void> write(SavedPlans plans);

  /// Forgets [personId]'s saved plans, and only theirs.
  Future<void> clear(String personId);
}
