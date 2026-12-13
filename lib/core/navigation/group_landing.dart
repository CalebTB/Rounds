import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_riverpod/misc.dart' show ProviderListenable;

import '../setup/setup_gate.dart';
import 'group_switch_motion.dart';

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
/// nothing, when [groupId] is selected already. From inside a one-off
/// (Sprint 17) the group's tabs come back, on Home, even for the group
/// selected under it.
///
/// From a widget: `selectGroup(ref.read, groupId)`.
bool selectGroup(
  T Function<T>(ProviderListenable<T> provider) read,
  String groupId, {
  String? landOn,
}) {
  final from = read(currentGroupIdProvider);
  final oneOff = read(currentOneOffIdProvider);
  if (from == groupId && oneOff == null) return false;
  // Every switch plays Motion 18's arrival, wherever it was picked.
  final leaving = oneOff ?? from;
  if (leaving != null) read(groupSwitchMotionProvider).picked(leaving);
  if (landOn != null) read(groupLandingProvider).set(landOn);
  read(setupGateProvider.notifier).groupSelected(groupId);
  return true;
}

/// Switches into the one-off with event [eventId], from the group
/// selector (Sprint 17): its tabs show, on its Event tab, with Motion 18's
/// crossfade on the selector's pill. False, changing nothing, when it is
/// the one-off the person is inside already.
///
/// From a widget: `selectOneOff(ref.read, eventId)`.
bool selectOneOff(
  T Function<T>(ProviderListenable<T> provider) read,
  String eventId,
) {
  final oneOff = read(currentOneOffIdProvider);
  if (oneOff == eventId) return false;
  final leaving = oneOff ?? read(currentGroupIdProvider);
  if (leaving != null) read(groupSwitchMotionProvider).picked(leaving);
  read(setupGateProvider.notifier).oneOffSelected(eventId);
  return true;
}
