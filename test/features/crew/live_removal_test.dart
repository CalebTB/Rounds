// Live removal (Sprint 8, Caleb: live; Done when: "A removed member loses
// the group's events at once on their own phone, and can rejoin with a new
// code"): while the tabs show, a removal on another phone sends the
// removed person to Join or start a group, with no message; a phone that
// missed it, offline, leaves once a read of the group is refused.
import 'package:flutter_test/flutter_test.dart';
import 'package:rounds/core/auth/stand_in/test_people.dart';
import 'package:rounds/core/navigation/app_routes.dart';
import 'package:rounds/core/widgets/toast/toast_view.dart';
import 'package:rounds/core/widgets/widgets.dart';
import 'package:rounds/features/crew/crew_screen.dart';
import 'package:rounds/features/home/home_screen.dart';
import 'package:rounds/features/join/join_or_start_screen.dart';

import '../../support/app_harness.dart';
import '../../support/fake_auth.dart';
import '../../support/fake_crew_repository.dart';
import '../../support/router_path.dart';
import 'crew_test_kit.dart';

final sam = testPeople[0];
final jordan = testPeople[1];

/// A crew whose live changes never arrive, as on a phone that is offline:
/// a removal on another phone isn't heard.
class QuietCrew extends FakeCrewRepository {
  QuietCrew({required super.caller});

  @override
  Stream<void> membershipChanges(String personId) => const Stream.empty();
}

/// Sam's group with Jordan in it, Jordan signed in on this phone.
({FakeAuth auth, FakeCrewRepository crew, String groupId}) jordansPhone({
  bool quiet = false,
}) {
  final auth = FakeAuth.signedInAs(jordan);
  final crew = quiet
      ? QuietCrew(caller: () => auth.current?.id)
      : FakeCrewRepository(caller: () => auth.current?.id);
  final groupId = crew.addGroup(
    name: 'The Usuals',
    members: [sam.id, jordan.id, testPeople[2].id],
  );
  return (auth: auth, crew: crew, groupId: groupId);
}

/// Checks this phone is on Join or start a group, with no tabs and no
/// message.
void expectOnJoin(WidgetTester tester) {
  expect(find.byType(JoinOrStartScreen), findsOneWidget);
  expect(routerPath(tester), AppRoutes.join);
  expect(find.byType(AppTabBar), findsNothing);
  expect(find.byType(HomeScreen), findsNothing);
  expect(find.byType(AppToastView), findsNothing);
}

void main() {
  testWidgets('removed on another phone while Home shows: straight to Join '
      'or start a group, with no message', (tester) async {
    final world = jordansPhone();
    await pumpApp(tester, auth: world.auth, crew: world.crew);
    expect(find.byType(HomeScreen), findsOneWidget);

    world.crew.removeElsewhere(world.groupId, jordan.id);
    await tester.pumpAndSettle();
    expectOnJoin(tester);
  });

  testWidgets('removed while Crew shows: the same', (tester) async {
    final world = jordansPhone();
    await pumpApp(tester, auth: world.auth, crew: world.crew);
    await openCrew(tester);

    world.crew.removeElsewhere(world.groupId, jordan.id);
    await tester.pumpAndSettle();
    expectOnJoin(tester);
    expect(find.byType(CrewScreen), findsNothing);
  });

  testWidgets('someone else removed: you stay where you are', (tester) async {
    final world = jordansPhone();
    await pumpApp(tester, auth: world.auth, crew: world.crew);
    await openCrew(tester);

    world.crew.removeElsewhere(world.groupId, testPeople[2].id);
    await tester.pumpAndSettle();
    expect(find.byType(CrewScreen).hitTestable(), findsOneWidget);
    expect(find.byType(JoinOrStartScreen), findsNothing);
  });

  testWidgets('a change that leaves you in the group keeps you there', (
    tester,
  ) async {
    final world = jordansPhone();
    await pumpApp(tester, auth: world.auth, crew: world.crew);

    // Jordan leaves on another phone and is let back in before the check
    // reads: still in the same group.
    world.crew.removeElsewhere(world.groupId, jordan.id);
    world.crew.addMember(world.groupId, jordan.id);
    await tester.pumpAndSettle();
    expect(find.byType(HomeScreen), findsOneWidget);
    expect(find.byType(JoinOrStartScreen), findsNothing);
  });

  testWidgets('a phone that missed the removal leaves once Crew\'s read is '
      'refused', (tester) async {
    final world = jordansPhone(quiet: true);
    await pumpApp(tester, auth: world.auth, crew: world.crew);
    await openCrew(tester);

    world.crew.removeElsewhere(world.groupId, jordan.id);
    await tester.pumpAndSettle();
    expect(find.byType(CrewScreen).hitTestable(), findsOneWidget);

    await pullDown(tester);
    await tester.pumpAndSettle();
    expectOnJoin(tester);
  });

  testWidgets('a phone that missed the removal leaves once Home\'s read is '
      'refused', (tester) async {
    final world = jordansPhone(quiet: true);
    await pumpApp(tester, auth: world.auth, crew: world.crew);

    world.crew.removeElsewhere(world.groupId, jordan.id);
    await tester.pumpAndSettle();
    expect(find.byType(HomeScreen), findsOneWidget);

    await tester.fling(find.byType(HomeScreen), const Offset(0, 500), 1000);
    await tester.pumpAndSettle();
    expectOnJoin(tester);
  });
}
