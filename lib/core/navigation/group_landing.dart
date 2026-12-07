import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_riverpod/misc.dart' show ProviderListenable;

import '../setup/setup_gate.dart';

/// Where the tabs land after the next switch of group, when it isn't the
/// current tab's root: a tapped push about another group lands on what it
/// is about (Sprint 16). `GroupSwitchReset` takes it as it resets the
/// tabs.
class GroupLanding {
  String? _location;

  /// The tabs land on [location] after the next switch of group.
  void set(String location) => _location = location;

  /// Where to land, once: null when the switch lands on the current tab's
  /// root.
  String? take() {
    final location = _location;
    _location = null;
    return location;
  }
}

/// The app's one [GroupLanding].
final groupLandingProvider = Provider<GroupLanding>((ref) => GroupLanding());

/// Selects [groupId], from the group selector or a push about it: every
/// tab goes back to its root for it (`GroupSwitchReset`), and lands on
/// [landOn] when given, or the current tab's root. False, changing
/// nothing, when [groupId] is selected already.
///
/// From a widget: `selectGroup(ref.read, groupId)`.
bool selectGroup(
  T Function<T>(ProviderListenable<T> provider) read,
  String groupId, {
  String? landOn,
}) {
  if (read(currentGroupIdProvider) == groupId) return false;
  if (landOn != null) read(groupLandingProvider).set(landOn);
  read(setupGateProvider.notifier).groupSelected(groupId);
  return true;
}
