// Themes piece 1, Part B (Builds 3): the theme follows the selected group.
// One-offs and every screen outside a group keep the app's own look, and
// a group with no theme, a free one among them, wears the app's own look.
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:rounds/core/appearance/group_theme_providers.dart';
import 'package:rounds/core/appearance/group_theme_source.dart';
import 'package:rounds/core/auth/session_lapse.dart';
import 'package:rounds/core/launch/launch_check.dart';
import 'package:rounds/core/navigation/route_gate.dart';
import 'package:rounds/core/setup/notify_ask.dart';
import 'package:rounds/core/setup/setup_gate.dart';
import 'package:rounds/core/setup/setup_stage.dart';
import 'package:rounds/core/theme/theme.dart';

/// A source that knows each group's theme by heart.
class FixedGroupThemes implements GroupThemeSource {
  const FixedGroupThemes(this.themes);

  final Map<String, GroupTheme> themes;

  @override
  GroupTheme themeOf(String groupId) => themes[groupId] ?? GroupTheme.original;
}

const _inTabs = RouteGate(
  session: SessionState.signedIn,
  stage: SetupStage.ready,
);

ProviderContainer _phone({
  RouteGate gate = _inTabs,
  String? groupId = 'usuals',
  GroupThemeSource? source,
  bool tryOffered = false,
}) {
  final container = ProviderContainer(
    overrides: [
      routeGateProvider.overrideWithValue(gate),
      currentGroupIdProvider.overrideWithValue(groupId),
      groupThemeSourceProvider.overrideWithValue(
        source ??
            const FixedGroupThemes({
              'usuals': GroupTheme.ocean,
              'climbers': GroupTheme.forest,
            }),
      ),
      tryGroupThemeOfferedProvider.overrideWithValue(tryOffered),
    ],
  );
  addTearDown(container.dispose);
  return container;
}

void main() {
  test('until a group\'s pick is kept somewhere, every group wears the '
      'app\'s own look', () {
    final container = ProviderContainer(
      overrides: [
        routeGateProvider.overrideWithValue(_inTabs),
        currentGroupIdProvider.overrideWithValue('usuals'),
      ],
    );
    addTearDown(container.dispose);
    expect(
      container.read(groupThemeSourceProvider).themeOf('usuals'),
      GroupTheme.original,
    );
    expect(container.read(shownGroupThemeProvider), GroupTheme.original);
    expect(container.read(tryGroupThemeOfferedProvider), isFalse);
  });

  test('the app shows the selected group\'s theme', () {
    expect(_phone().read(shownGroupThemeProvider), GroupTheme.ocean);
    expect(
      _phone(groupId: 'climbers').read(shownGroupThemeProvider),
      GroupTheme.forest,
    );
  });

  test('a group with no theme, as a free or lapsed one has none, shows the '
      'app\'s own look', () {
    expect(
      _phone(groupId: 'book club').read(shownGroupThemeProvider),
      GroupTheme.original,
    );
  });

  test('a one-off keeps the app\'s own look, even over a themed group', () {
    const gate = RouteGate(
      session: SessionState.signedIn,
      stage: SetupStage.ready,
      oneOffId: 'picnic',
    );
    expect(
      _phone(gate: gate).read(shownGroupThemeProvider),
      GroupTheme.original,
    );
  });

  test('outside a group the app keeps its own look: signed out, in setup, '
      'on Allow notifications, No connection and Update required', () {
    const outside = [
      RouteGate(session: SessionState.signedOut, stage: SetupStage.signedOut),
      RouteGate(session: SessionState.lapsed, stage: SetupStage.signedOut),
      RouteGate(session: SessionState.signedIn, stage: SetupStage.checking),
      RouteGate(session: SessionState.signedIn, stage: SetupStage.needsProfile),
      RouteGate(session: SessionState.signedIn, stage: SetupStage.needsGroup),
      RouteGate(
        session: SessionState.signedIn,
        stage: SetupStage.ready,
        notify: NotifyAsk.unknown,
      ),
      RouteGate(
        session: SessionState.signedIn,
        stage: SetupStage.ready,
        launch: LaunchCheck.noConnection,
      ),
      RouteGate(
        session: SessionState.signedIn,
        stage: SetupStage.ready,
        launch: LaunchCheck.updateRequired,
      ),
    ];
    for (final gate in outside) {
      expect(
        _phone(gate: gate).read(shownGroupThemeProvider),
        GroupTheme.original,
        reason: '$gate',
      );
    }
  });

  test('the version still on its way at launch doesn\'t hold the theme '
      'back', () {
    const gate = RouteGate(
      session: SessionState.signedIn,
      stage: SetupStage.ready,
      launch: LaunchCheck.checking,
    );
    expect(_phone(gate: gate).read(shownGroupThemeProvider), GroupTheme.ocean);
  });

  test('the app follows the source when a pick changes', () {
    final picks = <String, GroupTheme>{'usuals': GroupTheme.ocean};
    final source = Provider<GroupThemeSource>(
      (ref) => FixedGroupThemes(Map.of(picks)),
    );
    final container = ProviderContainer(
      overrides: [
        routeGateProvider.overrideWithValue(_inTabs),
        currentGroupIdProvider.overrideWithValue('usuals'),
        groupThemeSourceProvider.overrideWith((ref) => ref.watch(source)),
      ],
    );
    addTearDown(container.dispose);
    final seen = <GroupTheme>[];
    container.listen(
      shownGroupThemeProvider,
      (_, next) => seen.add(next),
      fireImmediately: true,
    );
    picks['usuals'] = GroupTheme.sunset;
    container.invalidate(source);
    expect(container.read(shownGroupThemeProvider), GroupTheme.sunset);
    expect(seen, [GroupTheme.ocean, GroupTheme.sunset]);
  });

  group('Try a theme', () {
    test('a tried theme shows for its group only, over what the group '
        'wears', () {
      final container = _phone(tryOffered: true);
      container
          .read(triedGroupThemesProvider.notifier)
          .wear('usuals', GroupTheme.mono);
      expect(container.read(shownGroupThemeProvider), GroupTheme.mono);
      expect(container.read(groupThemeProvider('climbers')), GroupTheme.forest);
      container
          .read(triedGroupThemesProvider.notifier)
          .wear('usuals', GroupTheme.original);
      expect(container.read(shownGroupThemeProvider), GroupTheme.original);
    });

    test('where it isn\'t offered, nothing tried shows', () {
      final container = _phone();
      container
          .read(triedGroupThemesProvider.notifier)
          .wear('usuals', GroupTheme.mono);
      expect(container.read(shownGroupThemeProvider), GroupTheme.ocean);
    });
  });
}
