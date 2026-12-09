// Home's saved plans (Sprint 15, MvpHomeOffline): each load is saved on
// the phone; offline, when Home can't load, the saved plans show with the
// offline banner, Balances from the saved overview; back online Home loads
// again, the banner says "Back online" and goes. With nothing saved, Home
// fails as it always has.
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:rounds/core/launch/launch_providers.dart';
import 'package:rounds/core/theme/theme.dart';
import 'package:rounds/core/widgets/widgets.dart';
import 'package:rounds/features/crew/crew_failure.dart';
import 'package:rounds/features/home/saved/saved_plans.dart';
import 'package:rounds/features/money/money_failure.dart';

import '../../support/app_harness.dart';
import '../../support/fake_auth.dart';
import '../../support/fake_money_repository.dart';
import '../../support/fake_online_status.dart';
import '../../support/fake_saved_plans_store.dart';
import '../../support/real_font.dart';
import '../../support/reachable.dart';
import '../../support/saved_plans_kit.dart';
import 'home_support.dart';

/// Sam's plans for [groupId], saved at 4:12 PM: Friendsgiving at 5 PM
/// today, and $18 owed to Jordan for Cabin weekend.
SavedPlans samsPlans(String groupId, {String title = 'Friendsgiving'}) =>
    savedPlans(
      personId: sam.id,
      groupId: groupId,
      group: savedGroup(
        id: groupId,
        name: usuals,
        memberIds: [sam.id, jordan.id],
        names: [sam.firstName, jordan.firstName],
      ),
      upcoming: [
        savedEvent(
          groupId: groupId,
          creatorId: sam.id,
          title: title,
          startsAt: DateTime(2026, 11, 28, 17),
        ),
      ],
      money: savedMoney(
        personId: sam.id,
        otherId: jordan.id,
        otherName: jordan.firstName,
      ),
      savedAt: DateTime(2026, 11, 28, 16, 12),
    );

/// Sam offline, with Home's group and money reads failing as they do with
/// no connection.
({
  FakeAuth auth,
  HomeCrew crew,
  String groupId,
  FakeMoneyRepository money,
  FakeOnlineStatus online,
})
offlineSam() {
  final auth = FakeAuth.signedInAs(sam);
  final world = groupOf(auth, [sam, jordan]);
  world.crew.groupError = const CrewFailure(CrewProblem.unreachable);
  final money = FakeMoneyRepository(me: () => auth.current?.id)
    ..failure = MoneyFailureKind.offline;
  return (
    auth: auth,
    crew: world.crew,
    groupId: world.groupId,
    money: money,
    online: FakeOnlineStatus(online: false),
  );
}

final savedAtLine = strings.offlineBannerSavedAtShort('4:12 PM');

void main() {
  setUpAll(loadRoboto);

  testWidgets('each load is saved for the person and group, with now', (
    tester,
  ) async {
    final auth = FakeAuth.signedInAs(sam);
    final world = groupOf(auth, [sam, jordan]);
    final store = FakeSavedPlansStore();
    await pumpApp(tester, auth: auth, crew: world.crew, savedPlans: store);

    final saved = store.of(sam.id, world.groupId)!;
    expect(saved.groupId, world.groupId);
    expect(saved.group.name, usuals);
    expect(saved.hasAnyEvent, isFalse);
    expect(saved.savedAt, testToday);
    expect(find.byType(OfflineBanner), findsNothing);
  });

  testWidgets('offline with plans saved: the banner, the saved Up next and '
      'Balances; back online it loads, says so, and the banner goes', (
    tester,
  ) async {
    final world = offlineSam();
    final store = FakeSavedPlansStore();
    store.put(samsPlans(world.groupId));
    await pumpApp(
      tester,
      auth: world.auth,
      crew: world.crew,
      money: world.money,
      online: world.online,
      savedPlans: store,
    );

    expect(find.byType(ErrorState), findsNothing);
    expect(onHome(strings.offlineBannerTitle), findsOneWidget);
    expect(onHome(savedAtLine), findsOneWidget);
    expect(onHome('Friendsgiving'), findsOneWidget);
    expect(onHome(strings.homeBalancesHeading), findsOneWidget);
    expect(onHome('Cabin weekend'), findsOneWidget);
    // The banner sits above the large title (MvpHomeOffline).
    expect(
      tester.getTopLeft(onHome(strings.offlineBannerTitle)).dy,
      lessThan(tester.getTopLeft(onHome(strings.tabHome)).dy),
    );
    // Nothing failed is saved over them.
    expect(store.written, isEmpty);
    // Motion 25's launch cover is told Home is ready.
    final container = ProviderScope.containerOf(
      tester.element(find.byType(Navigator).first),
    );
    expect(container.read(startUpArrivalProvider).home.value, isTrue);

    world.crew.groupError = null;
    world.money.failure = null;
    world.online.online = true;
    await tester.pumpAndSettle();
    expect(onHome(strings.offlineBannerBackOnline), findsOneWidget);
    expect(onHome(strings.offlineBannerTitle), findsNothing);
    // Home's own plans now: the group has no event yet.
    expect(onHome('Friendsgiving'), findsNothing);
    expect(onHome(strings.homeNewGetStarted), findsOneWidget);
    expect(store.of(sam.id, world.groupId)!.hasAnyEvent, isFalse);

    await tester.pump(OfflineBannerTiming.backOnlineFor);
    await tester.pumpAndSettle();
    expect(onHome(strings.offlineBannerBackOnline), findsNothing);
    expect(find.byType(OfflineBanner), findsNothing);
  });

  testWidgets('offline with nothing saved: the error state, as before', (
    tester,
  ) async {
    final world = offlineSam();
    await pumpApp(
      tester,
      auth: world.auth,
      crew: world.crew,
      money: world.money,
      online: world.online,
    );
    expect(find.byType(ErrorState), findsOneWidget);
    expect(find.byType(OfflineBanner), findsNothing);
  });

  testWidgets('offline with plans saved for another group: the error state', (
    tester,
  ) async {
    final world = offlineSam();
    final store = FakeSavedPlansStore();
    store.put(samsPlans('another-group'));
    await pumpApp(
      tester,
      auth: world.auth,
      crew: world.crew,
      money: world.money,
      online: world.online,
      savedPlans: store,
    );
    expect(find.byType(ErrorState), findsOneWidget);
    expect(onHome('Friendsgiving'), findsNothing);
  });

  for (final phone in [smallestPhone, largestPhone]) {
    for (final scale in [1.0, largestTextScale]) {
      testWidgets('offline Home holds on the ${phone.name} at ${scale}x text', (
        tester,
      ) async {
        final world = offlineSam();
        final store = FakeSavedPlansStore();
        store.put(
          samsPlans(
            world.groupId,
            title: 'Friendsgiving at the lake house, bring a dish',
          ),
        );
        await pumpApp(
          tester,
          auth: world.auth,
          crew: world.crew,
          money: world.money,
          online: world.online,
          savedPlans: store,
          phone: phone,
          textScale: scale,
        );
        expect(tester.takeException(), isNull);
        for (final line in [
          strings.offlineBannerTitle,
          savedAtLine,
          strings.tabHome,
          'Friendsgiving at the lake house, bring a dish',
          strings.homeBalancesHeading,
        ]) {
          await expectReachable(tester, onHome(line), tappable: false);
        }
        // Under the top bar: there the group's name in the selector is cut
        // short with an ellipsis by design (V2SelectorHome), checked by
        // group_selector_sizes_test.dart.
        expectNoBrokenWords(tester, within: find.byType(LoadView));
        expect(tester.takeException(), isNull);
      });
    }
  }
}
