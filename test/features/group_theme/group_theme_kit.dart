import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';
import 'package:rounds/core/auth/stand_in/test_people.dart';
import 'package:rounds/core/navigation/app_router.dart';
import 'package:rounds/core/navigation/app_routes.dart';
import 'package:rounds/core/navigation/push_page.dart';
import 'package:rounds/core/theme/theme.dart';
import 'package:rounds/core/widgets/widgets.dart';
import 'package:rounds/features/group_theme/group_theme_row.dart';
import 'package:rounds/features/group_theme/group_theme_route.dart';
import 'package:rounds/features/group_theme/group_theme_screen.dart';
import 'package:rounds/features/manage/manage_screen.dart';

import '../../support/app_harness.dart';
import '../../support/fake_auth.dart';
import '../../support/fake_crew_repository.dart';
import '../../support/fake_group_limits_repository.dart';
import '../../support/fake_group_theme_repository.dart';

final sam = testPeople[0];
final jordan = testPeople[1];
final alex = testPeople[2];

/// The Usuals, Sam's group with Jordan in it, with Rounds+ unless [plus] is
/// false, and the whole app over it, opened on its Group settings.
///
/// The app's own routes gain the picker once `hidden-1` is in; until then
/// the routes here are the kit's, each made from the real pages.
class ThemeWorld {
  ThemeWorld({
    TestPerson? me,
    Map<String, GroupTheme> Function(String usuals)? picks,
    bool plus = true,
  }) : auth = FakeAuth.signedInAs(me ?? sam) {
    crew = FakeCrewRepository(caller: () => auth.current?.id);
    usuals = crew.addGroup(name: 'The Usuals', members: [sam.id, jordan.id]);
    themes = FakeGroupThemeRepository(picks?.call(usuals));
    if (plus) limits.byGroup[usuals] = fakePlusGroupLimits;
  }

  final FakeAuth auth;
  late final FakeCrewRepository crew;
  late final String usuals;
  late final FakeGroupThemeRepository themes;
  final limits = FakeGroupLimitsRepository();
  final memory = MemoryGroupThemes();

  Future<void> pump(
    WidgetTester tester, {
    Phone phone = everydayPhone,
    double textScale = 1,
  }) => pumpApp(
    tester,
    auth: auth,
    crew: crew,
    groupLimits: limits,
    groupThemes: themes,
    groupThemeMemory: memory,
    phone: phone,
    textScale: textScale,
    overrides: [routerProvider.overrideWithValue(_router())],
  );

  GoRouter _router() => GoRouter(
    initialLocation: AppRoutes.crewManage,
    routes: [
      ShellRoute(
        builder: (context, state, child) => Material(
          type: MaterialType.transparency,
          child: ToastHost(child: child),
        ),
        routes: [
          GoRoute(
            path: AppRoutes.crew,
            builder: (context, state) => const SizedBox.shrink(),
            routes: [
              GoRoute(
                path: AppRoutes.manageSegment,
                pageBuilder: (context, state) =>
                    pushPage(state, const ManageScreen()),
                routes: [groupThemeRoute()],
              ),
            ],
          ),
        ],
      ),
    ],
  );
}

/// [finder] on the picker only.
Finder onPicker(Finder finder) =>
    find.descendant(of: find.byType(GroupThemeScreen), matching: finder);

/// The picker's row for [theme].
Finder themeRow(GroupTheme theme) => onPicker(
  find.byWidgetPredicate((w) => w is GroupThemeRow && w.theme == theme),
);

/// The theme the picker has its check on.
GroupTheme checked(WidgetTester tester) => tester
    .widgetList<GroupThemeRow>(find.byType(GroupThemeRow))
    .singleWhere((row) => row.picked)
    .theme;

/// Group settings' Theme row.
Finder settingsRow() => find.descendant(
  of: find.byType(ManageScreen),
  matching: find.widgetWithText(AppListRow, strings.groupThemeTitle),
);

/// Opens the picker from Group settings' Theme row.
Future<void> openPicker(WidgetTester tester) async {
  await tester.ensureVisible(settingsRow());
  await tester.pumpAndSettle();
  await tester.tap(settingsRow());
  await tester.pumpAndSettle();
}

/// The colours the page of type [page] shows now.
AppColors coloursOn(WidgetTester tester, Type page) => Theme.of(
  tester.element(find.byType(page, skipOffstage: false)),
).extension<AppColors>()!;
