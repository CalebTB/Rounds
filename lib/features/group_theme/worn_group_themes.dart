import 'package:flutter/foundation.dart';

import '../../core/appearance/group_theme_source.dart';
import '../../core/theme/theme.dart';

/// What each of the person's groups wears now: its owner's pick while it
/// has Rounds+, and the app's own look otherwise.
@immutable
class WornGroupThemes implements GroupThemeSource {
  const WornGroupThemes(this.themes, {required this.settled});

  /// With nobody signed in: every group in the app's own look.
  static const none = WornGroupThemes({}, settled: false);

  /// The themes, by the group's id. A group in the app's own look is left
  /// out.
  final Map<String, GroupTheme> themes;

  /// Whether every pick and every group's Rounds+ behind it is known, so
  /// this is worth keeping for the next open. Until then the phone's copy
  /// fills in.
  final bool settled;

  @override
  GroupTheme themeOf(String groupId) => themes[groupId] ?? GroupTheme.original;

  @override
  bool operator ==(Object other) =>
      other is WornGroupThemes &&
      other.settled == settled &&
      mapEquals(other.themes, themes);

  @override
  int get hashCode => Object.hash(
    settled,
    Object.hashAllUnordered([
      for (final MapEntry(:key, :value) in themes.entries)
        Object.hash(key, value),
    ]),
  );
}
