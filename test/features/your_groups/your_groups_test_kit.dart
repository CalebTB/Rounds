import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';
import 'package:rounds/core/auth/stand_in/test_people.dart';
import 'package:rounds/core/navigation/app_routes.dart';
import 'package:rounds/core/navigation/app_shell.dart';

import '../../support/app_harness.dart';
import '../../support/fake_auth.dart';
import '../../support/fake_crew_repository.dart';
import '../../support/fake_groups_repository.dart';
import '../../support/fake_last_group_store.dart';

final sam = testPeople[0];
final jordan = testPeople[1];
final alex = testPeople[2];

/// Sam in two groups, oldest joined first: The Usuals, which Sam owns, and
/// Climbers, which Jordan owns. The Usuals is selected.
class TwoGroups {
  TwoGroups() {
    crew = FakeCrewRepository(caller: () => auth.current?.id);
    usuals = crew.addGroup(
      name: 'The Usuals',
      members: [sam.id, jordan.id, alex.id],
    );
    climbers = crew.addGroup(name: 'Climbers', members: [jordan.id, sam.id]);
    groups = FakeGroupsRepository(crew, caller: () => auth.current?.id);
  }

  final auth = FakeAuth.signedInAs(sam);
  final lastGroup = FakeLastGroupStore();
  late final FakeCrewRepository crew;
  late final FakeGroupsRepository groups;
  late final String usuals;
  late final String climbers;

  Future<void> pump(
    WidgetTester tester, {
    Phone phone = everydayPhone,
    double textScale = 1,
  }) => pumpApp(
    tester,
    auth: auth,
    crew: crew,
    groups: groups,
    lastGroup: lastGroup,
    phone: phone,
    textScale: textScale,
  );
}

ProviderContainer containerOf(WidgetTester tester) =>
    ProviderScope.containerOf(tester.element(find.byType(AppShell)));

GoRouter routerOf(WidgetTester tester) =>
    GoRouter.of(tester.element(find.byType(AppShell)));

/// Goes to [location] and lets everything settle.
Future<void> goTo(WidgetTester tester, String location) async {
  routerOf(tester).go(location);
  await tester.pumpAndSettle();
}

/// Your groups, over Your profile in Home.
final yourGroupsOnHome = AppRoutes.youGroupsOn(AppRoutes.home);

/// Taps [finder] and lets everything settle.
Future<void> tapAndSettle(WidgetTester tester, Finder finder) async {
  await tester.ensureVisible(finder);
  await tester.pumpAndSettle();
  await tester.tap(finder);
  await tester.pumpAndSettle();
}
