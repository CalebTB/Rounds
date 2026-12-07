import 'saved_plans.dart';
import 'saved_plans_store.dart';

/// Keeps nothing: the store an app started without `main.dart`'s override
/// has, as every test is unless it brings its own. It never touches the
/// phone's storage, so no read waits on a plugin that isn't there.
class NoSavedPlansStore implements SavedPlansStore {
  const NoSavedPlansStore();

  @override
  Future<SavedPlans?> read(String personId, String groupId) async => null;

  @override
  Future<void> write(SavedPlans plans) async {}

  @override
  Future<void> clear(String personId, {String? groupId}) async {}
}
