import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../launch/launch_check.dart';
import '../navigation/route_gate.dart';
import '../setup/setup_gate.dart';
import '../theme/theme.dart';
import 'group_theme_source.dart';

/// Where each group's theme is read from (themes-1). `main()` fills it from
/// the groups' picks (`groupThemeOverrides`): it is rebuilt whenever a
/// pick, or a group's Rounds+, changes, and the app follows. Unfilled,
/// every group wears the app's own look.
final groupThemeSourceProvider = Provider<GroupThemeSource>(
  (ref) => const NoGroupThemes(),
);

/// Keeps every group's theme current while the app is in front
/// (`GroupThemeFade` watches it, through `WhileShown`): filled, as the
/// source is, by wherever a group's pick is kept.
final liveGroupThemesProvider = Provider.autoDispose<void>((ref) {});

/// The theme the group with [groupId] wears on this phone, as its source
/// says.
final groupThemeProvider = Provider.family<GroupTheme, String>(
  (ref, groupId) => ref.watch(groupThemeSourceProvider).themeOf(groupId),
);

/// The look the whole app shows now (themes-1, Builds 3): the selected
/// group's theme on every screen while a group's tabs can be reached, and
/// the app's own look everywhere else: signed out, in setup, inside a
/// one-off, and on No connection and Update required.
final shownGroupThemeProvider = Provider<GroupTheme>((ref) {
  final gate = ref.watch(routeGateProvider);
  final stopped =
      gate.launch == LaunchCheck.noConnection ||
      gate.launch == LaunchCheck.updateRequired;
  if (!gate.tabsOpen || stopped || gate.oneOffId != null) {
    return GroupTheme.original;
  }
  final groupId = ref.watch(currentGroupIdProvider);
  if (groupId == null) return GroupTheme.original;
  return ref.watch(groupThemeProvider(groupId));
});
