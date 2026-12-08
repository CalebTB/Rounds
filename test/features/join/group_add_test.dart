// Start or join another group (V2GroupAdd, Sprint 16): risen over the tabs
// from the group selector, with Cancel. A join or start that works lands
// on the new group's Home and keeps the first; Cancel goes back to the
// group you were in.
import 'dart:async';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';
import 'package:rounds/core/auth/stand_in/test_people.dart';
import 'package:rounds/core/navigation/app_routes.dart';
import 'package:rounds/core/setup/setup_gate.dart';
import 'package:rounds/core/widgets/widgets.dart';
import 'package:rounds/features/home/home_screen.dart';
import 'package:rounds/features/join/group_add_screen.dart';

import '../../support/app_harness.dart';
import '../../support/fake_auth.dart';
import '../../support/fake_crew_repository.dart';
import '../../support/fake_profile_repository.dart';
import '../../support/reachable.dart';
import '../../support/real_font.dart';
import '../../support/router_path.dart';
import 'join_or_start_test_world.dart';

final taylor = testPeople[6];
final sam = testPeople[0];
const bookClubCode = 'K7Q2XMAB';

class _World {
  _World() : auth = FakeAuth.signedInAs(taylor) {
    profiles = FakeProfileRepository(withProfile: [sam.id, taylor.id]);
    crew = FakeCrewRepository(
      caller: () => auth.current?.id,
      profiles: profiles,
    );
    usuals = crew.addGroup(name: 'The Usuals', members: [taylor.id, sam.id]);
    bookClub = crew.addGroup(name: 'Book Club', members: [sam.id]);
    crew.addInvite(bookClub, bookClubCode, expiresAt: DateTime(2027));
  }

  final FakeAuth auth;
  late final FakeProfileRepository profiles;
  late final FakeCrewRepository crew;
  late final String usuals;
  late final String bookClub;

  Future<void> open(
    WidgetTester tester, {
    Phone phone = everydayPhone,
    double textScale = 1,
  }) async {
    await pumpApp(
      tester,
      auth: auth,
      profiles: profiles,
      crew: crew,
      phone: phone,
      textScale: textScale,
    );
    expect(find.byType(HomeScreen), findsOneWidget);
    unawaited(
      GoRouter.of(
        tester.element(find.byType(AppTabBar)),
      ).push(AppRoutes.groupAdd),
    );
    await tester.pumpAndSettle();
    expect(find.byType(GroupAddScreen), findsOneWidget);
  }
}

String? selected(WidgetTester tester) => ProviderScope.containerOf(
  tester.element(find.byType(AppTabBar)),
).read(currentGroupIdProvider);

void main() {
  setUpAll(loadRoboto);

  testWidgets('its own heading and Cancel, over the tabs', (tester) async {
    await _World().open(tester);
    expect(find.text(strings.groupAddTitle), findsOneWidget);
    expect(find.text(strings.groupAddHeading), findsOneWidget);
    expect(find.text(strings.groupAddNote), findsOneWidget);
    expect(find.text(strings.joinTitle), findsNothing);
  });

  testWidgets('joining lands on the new group\'s Home and keeps the first', (
    tester,
  ) async {
    final world = _World();
    await world.open(tester);
    await typeInto(tester, codeField, 'k7q2 xmab');
    await tester.tap(mainButton);
    await tester.pumpAndSettle();

    expect(find.byType(GroupAddScreen), findsNothing);
    expect(find.byType(HomeScreen), findsOneWidget);
    expect(routerPath(tester), AppRoutes.home);
    expect(selected(tester), world.bookClub);
    expect(world.crew.groupsOf(taylor.id), [world.usuals, world.bookClub]);
  });

  testWidgets('starting lands on the new group\'s Home and keeps the first', (
    tester,
  ) async {
    final world = _World();
    await world.open(tester);
    await typeInto(tester, groupNameField, 'Supper Club');
    await tester.tap(mainButton);
    await tester.pumpAndSettle();

    expect(find.byType(HomeScreen), findsOneWidget);
    final groups = world.crew.groupsOf(taylor.id);
    expect(groups, hasLength(2));
    expect(groups.first, world.usuals);
    expect(selected(tester), groups.last);
  });

  testWidgets('a code for the group already selected opens its Home', (
    tester,
  ) async {
    final world = _World();
    world.crew.addInvite(world.usuals, 'ZZZZ2345', expiresAt: DateTime(2027));
    await world.open(tester);
    await typeInto(tester, codeField, 'ZZZZ2345');
    await tester.tap(mainButton);
    await tester.pumpAndSettle();

    expect(find.byType(GroupAddScreen), findsNothing);
    expect(routerPath(tester), AppRoutes.home);
    expect(selected(tester), world.usuals);
  });

  testWidgets('Cancel goes back to the group you were in', (tester) async {
    final world = _World();
    await world.open(tester);
    await tester.tap(find.text(strings.topBarCancel));
    await tester.pumpAndSettle();

    expect(find.byType(GroupAddScreen), findsNothing);
    expect(find.byType(HomeScreen), findsOneWidget);
    expect(selected(tester), world.usuals);
    expect(world.crew.groupsOf(taylor.id), [world.usuals]);
  });

  for (final phone in [smallestPhone, largestPhone]) {
    testWidgets('fits on the ${phone.name} at the largest text', (
      tester,
    ) async {
      await _World().open(tester, phone: phone, textScale: largestTextScale);
      await expectReachable(tester, mainButton, whole: true);
      expectNoBrokenWords(tester, within: find.byType(GroupAddScreen));
      expect(tester.takeException(), isNull);
    });
  }
}
