// Themes piece 1 (the join) · The theme picker: Group settings with its
// Theme row, as Sam who owns The Usuals and as a member reads it, and the
// picker with each look picked and with a save that failed. The Usuals has
// Rounds+, which Sam bought, and the boards' album of 85 photos. The boards' Jordan owns the
// group on the member's board; here it is Sam, and Taylor reads it.
//
// The four themes on the app's own screens are `theme_shots.dart`'s.
import 'package:flutter_test/flutter_test.dart';
import 'package:rounds/core/auth/stand_in/test_people.dart';
import 'package:rounds/core/theme/theme.dart';

import '../features/group_theme/group_theme_kit.dart'
    show openPicker, sam, themeRow;
import '../features/manage/manage_test_kit.dart' show openManage;
import '../features/plus/manage/plus_row_kit.dart' show passOf;
import '../features/photos/album/album_test_kit.dart'
    show AlbumWorld, boardAlbum, taylor, zone;
import '../support/app_harness.dart';
import '../support/fake_group_limits_repository.dart';
import '../support/fake_group_theme_repository.dart';
import '../support/fake_pass_repository.dart';
import 'board_shot.dart';

/// Group settings as [me] opens it, The Usuals wearing [theme]. Gives the
/// owners' picks.
Future<FakeGroupThemeRepository> _settings(
  WidgetTester tester, {
  required TestPerson me,
  GroupTheme theme = GroupTheme.original,
}) async {
  final AlbumWorld(:world, :photos, :groupId) = AlbumWorld(
    me: me,
    album: boardAlbum,
  );
  final themes = FakeGroupThemeRepository({groupId: theme});
  await pumpApp(
    tester,
    auth: world.auth,
    crew: world.crew,
    events: world.events,
    clock: world.clock,
    timeZone: zone,
    eventPhotos: photos,
    groupLimits: FakeGroupLimitsRepository(limits: fakePlusGroupLimits),
    groupThemes: themes,
    passes: FakePassRepository()..byGroup[groupId] = passOf(sam, me: me),
  );
  await openManage(tester);
  return themes;
}

/// The picker as Sam opens it, [theme] picked.
Future<FakeGroupThemeRepository> _picker(
  WidgetTester tester, [
  GroupTheme theme = GroupTheme.original,
]) async {
  final themes = await _settings(tester, me: sam, theme: theme);
  await openPicker(tester);
  return themes;
}

final themes1Shots = [
  BoardShot(
    board: 'V2ThemeSettings',
    dark: 'DarkV2ThemeSettings',
    open: (tester) => _settings(tester, me: sam),
  ),
  BoardShot(board: 'V2ThemePick', dark: 'DarkV2ThemePick', open: _picker),
  BoardShot(
    board: 'V2ThemePicked',
    dark: 'DarkV2ThemePicked',
    open: (tester) => _picker(tester, GroupTheme.ocean),
  ),
  BoardShot(
    board: 'V2ThemeSettingsPicked',
    dark: 'DarkV2ThemeSettingsPicked',
    open: (tester) => _settings(tester, me: sam, theme: GroupTheme.ocean),
  ),
  BoardShot(
    board: 'V2ThemeFailed',
    dark: 'DarkV2ThemeFailed',
    open: (tester) async {
      final themes = await _picker(tester);
      themes.setError = Exception('no connection');
      await tester.tap(themeRow(GroupTheme.ocean));
      await tester.pumpAndSettle();
    },
  ),
  BoardShot(
    board: 'V2ThemeMember',
    dark: 'DarkV2ThemeMember',
    open: (tester) => _settings(tester, me: taylor, theme: GroupTheme.ocean),
  ),
  BoardShot(
    board: 'V2ThemePickedForest',
    dark: 'DarkV2ThemePickedForest',
    open: (tester) => _picker(tester, GroupTheme.forest),
  ),
  BoardShot(
    board: 'V2ThemePickedSunset',
    dark: 'DarkV2ThemePickedSunset',
    open: (tester) => _picker(tester, GroupTheme.sunset),
  ),
  BoardShot(
    board: 'V2ThemePickedMono',
    dark: 'DarkV2ThemePickedMono',
    open: (tester) => _picker(tester, GroupTheme.mono),
  ),
];
