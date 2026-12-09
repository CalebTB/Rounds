// Inside a one-off (Sprint 17; V2OneOffInside, V2OneOffGuests,
// V2OneOffSettings): the Event tab is its event page, See all switches to
// Guests and the Costs card to Money; Guests lists everyone on it by
// answer, web guests included; Settings mutes it, leaves it (asking
// first, then back to the group, or Start or join with none), and opens
// the You screens.
import 'package:flutter_test/flutter_test.dart';
import 'package:rounds/core/navigation/app_routes.dart';
import 'package:rounds/core/widgets/widgets.dart';

import '../../support/app_harness.dart';
import 'one_off_world.dart';

void main() {
  Future<OneOffWorld> inside(
    WidgetTester tester,
    String Function(OneOffWorld world) pick, {
    bool inGroup = true,
    Phone phone = everydayPhone,
    double textScale = 1,
  }) async {
    final world = OneOffWorld(inGroup: inGroup);
    world.lastGroup.oneOffs[sam.id] = pick(world);
    await world.pump(tester, phone: phone, textScale: textScale);
    expect(locationOf(tester), AppRoutes.oneOffEvent);
    return world;
  }

  Finder switchFor(String label) => find.byWidgetPredicate(
    (widget) => widget is AppSwitch && widget.semanticLabel == label,
  );

  testWidgets('the Event tab is the event page; See all switches to Guests '
      'and the Costs card to Money', (tester) async {
    await inside(tester, (world) => world.housewarming);
    expect(find.text('Maya’s housewarming'), findsWidgets);
    expect(find.text(strings.oneOffCostsNone), findsOneWidget);
    // Alex answered on the web: counted with everyone else.
    expect(find.text(strings.eventCounts(3, 1, 1)), findsOneWidget);
    await tester.tap(find.text(strings.eventSeeAll));
    await tester.pumpAndSettle();
    expect(locationOf(tester), AppRoutes.oneOffGuests);
    await openTab(tester, strings.oneOffTabEvent);
    await tester.ensureVisible(find.text(strings.oneOffCostsNone));
    await tester.pumpAndSettle();
    await tester.tap(find.text(strings.oneOffCostsNone));
    await tester.pumpAndSettle();
    expect(locationOf(tester), AppRoutes.oneOffMoney);
  });

  testWidgets('Guests lists everyone on it by answer, the web guest too', (
    tester,
  ) async {
    await inside(tester, (world) => world.housewarming);
    await openTab(tester, strings.oneOffTabGuests);
    expect(find.text(strings.oneOffGuestsTitle).hitTestable(), findsWidgets);
    expect(
      find.text(strings.guestsNoReplySection(1).toUpperCase()),
      findsOneWidget,
    );
    expect(
      find.text(strings.guestsGoingSection(3).toUpperCase()),
      findsOneWidget,
    );
    expect(
      find.text(strings.guestsMaybeSection(1).toUpperCase()),
      findsOneWidget,
    );
    expect(find.text('Alex'), findsOneWidget);
    expect(find.text(strings.guestsYou), findsOneWidget);
    expect(find.text(strings.guestsHost), findsOneWidget);
  });

  testWidgets('Settings mutes the one-off', (tester) async {
    final world = await inside(tester, (world) => world.housewarming);
    await openTab(tester, strings.oneOffTabSettings);
    expect(find.text(strings.oneOffSettingsThis.toUpperCase()), findsWidgets);
    await tester.tap(switchFor(strings.oneOffMuteTitle));
    await tester.pumpAndSettle();
    expect(world.oneOffs.mutes, [(eventId: world.housewarming, muted: true)]);
    expect(
      tester.widget<AppSwitch>(switchFor(strings.oneOffMuteTitle)).value,
      isTrue,
    );
  });

  testWidgets('a guest leaves after the confirm, and lands in the group', (
    tester,
  ) async {
    final world = await inside(tester, (world) => world.housewarming);
    await openTab(tester, strings.oneOffTabSettings);
    await tester.tap(find.text(strings.oneOffLeave));
    await tester.pumpAndSettle();
    expect(
      find.text(strings.oneOffLeaveAskTitle('Maya’s housewarming')),
      findsOneWidget,
    );
    await tester.tap(find.text(strings.oneOffLeaveConfirm));
    await tester.pumpAndSettle();
    expect(world.oneOffs.left, [world.housewarming]);
    expect(locationOf(tester), AppRoutes.home);
  });

  testWidgets('leaving with no group goes to Start or join', (tester) async {
    final world = await inside(
      tester,
      (world) => world.gameNight,
      inGroup: false,
    );
    await openTab(tester, strings.oneOffTabSettings);
    await tester.tap(find.text(strings.oneOffLeave));
    await tester.pumpAndSettle();
    expect(find.text(strings.oneOffLeaveAskHost), findsOneWidget);
    await tester.tap(find.text(strings.oneOffLeaveConfirm));
    await tester.pumpAndSettle();
    expect(world.oneOffs.left, [world.gameNight]);
    expect(
      routerOfApp(tester).routerDelegate.currentConfiguration.uri.path,
      AppRoutes.join,
    );
  });

  testWidgets('the host can\'t leave a one-off that isn\'t over', (
    tester,
  ) async {
    await inside(tester, (world) => world.birthday);
    await openTab(tester, strings.oneOffTabSettings);
    expect(find.text(strings.oneOffLeave), findsNothing);
    expect(find.text(strings.oneOffMuteTitle), findsOneWidget);
  });

  testWidgets('Profile and pay links opens Your profile inside Settings', (
    tester,
  ) async {
    await inside(tester, (world) => world.birthday);
    await openTab(tester, strings.oneOffTabSettings);
    await tester.tap(find.text(strings.oneOffSettingsProfile));
    await tester.pumpAndSettle();
    expect(locationOf(tester), AppRoutes.youOn(AppRoutes.oneOffSettings));
  });

  testWidgets('every tab holds on the smallest phone at the largest text', (
    tester,
  ) async {
    await inside(
      tester,
      (world) => world.housewarming,
      phone: smallestPhone,
      textScale: largestTextScale,
    );
    expect(tester.takeException(), isNull);
    for (final label in [
      strings.oneOffTabGuests,
      strings.tabMoney,
      strings.oneOffTabSettings,
    ]) {
      await openTab(tester, label);
      expect(tester.takeException(), isNull, reason: label);
    }
  });
}
