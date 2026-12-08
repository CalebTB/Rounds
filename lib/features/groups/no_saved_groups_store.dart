import 'group_summary.dart';
import 'saved_groups_store.dart';

/// Keeps nothing: the store an app started without `main.dart`'s override
/// has, so no test waits on the phone's storage unless it brings its own.
class NoSavedGroupsStore implements SavedGroupsStore {
  const NoSavedGroupsStore();

  @override
  Future<List<GroupSummary>?> read(String personId) async => null;

  @override
  Future<void> write(String personId, List<GroupSummary> groups) async {}

  @override
  Future<void> clear(String personId) async {}
}
