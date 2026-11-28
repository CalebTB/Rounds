// Invite to group is pushed inside the Crew tab and keeps the tab bar
// (decision 1); Home's Invite buttons open it on the Crew tab, so its back
// button reads Crew, as MvpCrewInvite draws it.
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';
import 'package:rounds/core/auth/stand_in/test_people.dart';
import 'package:rounds/core/navigation/app_routes.dart';
import 'package:rounds/core/widgets/tab_bar/tab_bar_tab.dart';
import 'package:rounds/core/widgets/top_bar/top_bar_back.dart';
import 'package:rounds/core/widgets/widgets.dart';
import 'package:rounds/features/crew/crew_screen.dart';
import 'package:rounds/features/crew/invite_screen.dart';
import 'package:rounds/features/home/home_screen.dart';

import '../../support/app_harness.dart';
import '../../support/fake_auth.dart';

/// Which tab the tab bar marks as current.
int currentTab(WidgetTester tester) {
  final tabs = find.byType(TabBarTab);
  for (var i = 0; i < tabs.evaluate().length; i++) {
    final node = tester.getSemantics(tabs.at(i));
    if (isSemantics(isSelected: true).matches(node, {})) return i;
  }
  return -1;
}

GoRouter routerFrom(WidgetTester tester, Type screen) =>
    GoRouter.of(tester.element(find.byType(screen)));

Future<void> expectInviteOnCrew(WidgetTester tester) async {
  expect(find.byType(InviteScreen), findsOneWidget);
  // Home's step 1 has the same words, on its own tab underneath.
  expect(
    find.descendant(
      of: find.byType(InviteScreen),
      matching: find.text(strings.inviteTitle),
    ),
    findsOneWidget,
  );
  expect(find.byType(AppTabBar), findsOneWidget);
  expect(currentTab(tester), 2);
  expect(
    find.descendant(
      of: find.byType(TopBarBack),
      matching: find.text(strings.tabCrew),
    ),
    findsOneWidget,
  );
}

void main() {
  testWidgets('from Crew it pushes in, keeps the tab bar and goes back to '
      'Crew', (tester) async {
    final semantics = tester.ensureSemantics();
    await pumpApp(tester, auth: FakeAuth.signedInAs(testPeople.first));
    await tester.tap(tabBarLabel(strings.tabCrew));
    await tester.pumpAndSettle();

    routerFrom(tester, CrewScreen).go(AppRoutes.crewInvite);
    await tester.pumpAndSettle();
    await expectInviteOnCrew(tester);

    await tester.tap(find.byType(TopBarBack));
    await tester.pumpAndSettle();
    expect(find.byType(InviteScreen), findsNothing);
    expect(find.byType(CrewScreen).hitTestable(), findsOneWidget);
    semantics.dispose();
  });

  testWidgets('from Home it opens on the Crew tab, its back reading Crew', (
    tester,
  ) async {
    final semantics = tester.ensureSemantics();
    await pumpApp(tester, auth: FakeAuth.signedInAs(testPeople.first));
    expect(find.byType(HomeScreen).hitTestable(), findsOneWidget);

    routerFrom(tester, HomeScreen).go(AppRoutes.crewInvite);
    await tester.pumpAndSettle();
    await expectInviteOnCrew(tester);

    await tester.tap(find.byType(TopBarBack));
    await tester.pumpAndSettle();
    expect(find.byType(CrewScreen).hitTestable(), findsOneWidget);
    expect(currentTab(tester), 2);
    semantics.dispose();
  });
}
