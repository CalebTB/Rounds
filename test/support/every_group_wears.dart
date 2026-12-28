import 'package:flutter_riverpod/misc.dart' show Override;
import 'package:flutter_test/flutter_test.dart';
import 'package:rounds/core/theme/theme.dart';
import 'package:rounds/features/group_theme/group_theme_providers.dart';
import 'package:rounds/features/group_theme/worn_group_themes.dart';

/// Puts every group in [theme] in each app the test pumps from here on
/// (`appOnFakes`), whatever its owner picked and with or without Rounds+,
/// until the test ends. The theme shots use it to draw another board's shot
/// in a theme, with nothing else about it changed (themes-1).
void everyGroupWears(GroupTheme theme) {
  _worn = _EveryGroup(theme);
  addTearDown(() => _worn = null);
}

/// What [everyGroupWears] changes in the app on fakes: nothing unless the
/// test has called it.
List<Override> everyGroupWearsOverrides() => [
  if (_worn case final worn?) wornGroupThemesProvider.overrideWithValue(worn),
];

_EveryGroup? _worn;

class _EveryGroup extends WornGroupThemes {
  const _EveryGroup(this.theme) : super(const {}, settled: false);

  final GroupTheme theme;

  @override
  GroupTheme themeOf(String groupId) => theme;

  @override
  bool operator ==(Object other) =>
      other is _EveryGroup && other.theme == theme;

  @override
  int get hashCode => theme.hashCode;
}
