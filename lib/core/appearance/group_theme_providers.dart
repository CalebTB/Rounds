import 'package:flutter/foundation.dart' show kReleaseMode;
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../launch/launch_check.dart';
import '../navigation/route_gate.dart';
import '../setup/setup_gate.dart';
import '../theme/theme.dart';
import 'group_theme_source.dart';

/// Where each group's theme is read from (themes-1). Every group wears the
/// app's own look until the group's setting fills this: it is rebuilt
/// whenever a pick, or a group's Rounds+, changes, and the app follows.
final groupThemeSourceProvider = Provider<GroupThemeSource>(
  (ref) => const NoGroupThemes(),
);

/// Whether "Try a theme" is offered in Settings. `main()` turns it on in
/// development and profile builds only, as "Sign in as" is; off in tests
/// that don't ask for it. `kReleaseMode` is a constant, so a release build
/// keeps neither the row nor what it tried.
final tryGroupThemeOfferedProvider = Provider<bool>((ref) => false);

/// The themes tried on this phone from Settings' "Try a theme", by group:
/// a way to see a theme before a group can be given one. Kept until the
/// app closes, and never sent anywhere.
final triedGroupThemesProvider =
    NotifierProvider<TriedGroupThemes, Map<String, GroupTheme>>(
      TriedGroupThemes.new,
    );

class TriedGroupThemes extends Notifier<Map<String, GroupTheme>> {
  @override
  Map<String, GroupTheme> build() => const {};

  /// The group with [groupId] wears [theme] on this phone.
  void wear(String groupId, GroupTheme theme) {
    if (state[groupId] == theme) return;
    state = {...state, groupId: theme};
  }
}

/// The theme the group with [groupId] wears on this phone: what its source
/// says, or, where the build offers it, the one tried from Settings.
final groupThemeProvider = Provider.family<GroupTheme, String>((ref, groupId) {
  if (!kReleaseMode && ref.watch(tryGroupThemeOfferedProvider)) {
    final tried = ref.watch(
      triedGroupThemesProvider.select((tried) => tried[groupId]),
    );
    if (tried != null) return tried;
  }
  return ref.watch(groupThemeSourceProvider).themeOf(groupId);
});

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
