// The smaller lines of Sprint 17: who invited you on the selector's row
// for a one-off you're a guest on, "Invited 5 days ago" on its guest list,
// your name and pay links under Profile and pay links, and Your profile
// with no group (V2GroupSelector, V2OneOffGuests, V2OneOffSettings).
import 'package:flutter_test/flutter_test.dart';
import 'package:rounds/core/navigation/app_routes.dart';
import 'package:rounds/features/money/pay_links.dart';
import 'package:rounds/features/one_offs/event_person.dart';
import 'package:rounds/features/one_offs/one_off.dart';

import '../../support/app_harness.dart';
import 'one_off_world.dart';

void main() {
  Future<OneOffWorld> inHousewarming(
    WidgetTester tester, {
    bool inGroup = true,
    void Function(OneOffWorld world)? before,
  }) async {
    final world = OneOffWorld(inGroup: inGroup);
    world.lastGroup.oneOffs[sam.id] = world.housewarming;
    before?.call(world);
    await world.pump(tester);
    expect(locationOf(tester), AppRoutes.oneOffEvent);
    return world;
  }

  testWidgets('the selector says who invited you to a one-off', (tester) async {
    await inHousewarming(
      tester,
      before: (world) => world.oneOffs.oneOffs[sam.id] = [
        for (final one in world.oneOffs.oneOffs[sam.id]!)
          one.eventId == world.housewarming
              ? OneOff(
                  eventId: one.eventId,
                  title: one.title,
                  startsAt: one.startsAt,
                  endsAt: one.endsAt,
                  timeZone: one.timeZone,
                  muted: one.muted,
                  isHost: one.isHost,
                  hostName: 'Jordan',
                )
              : one,
      ],
    );
    await tester.tap(pill);
    await tester.pumpAndSettle();
    expect(
      find.text(strings.groupSelectorOneOffInvited('Sat, Dec 5', 'Jordan')),
      findsOneWidget,
    );
  });

  testWidgets('a guest with no answer yet says when they were invited', (
    tester,
  ) async {
    await inHousewarming(
      tester,
      before: (world) => world.oneOffs.people[world.housewarming] = [
        for (final person in world.oneOffs.people[world.housewarming]!)
          person.userId == sam.id
              ? EventPerson(
                  kind: person.kind,
                  userId: person.userId,
                  displayName: person.displayName,
                  isHost: false,
                  invitedAt: testToday.subtract(const Duration(days: 5)),
                )
              : person,
      ],
    );
    await openTab(tester, strings.oneOffTabGuests);
    expect(find.textContaining(strings.guestsInvited(5)), findsOneWidget);
  });

  testWidgets('Profile and pay links says your name and your pay links', (
    tester,
  ) async {
    await inHousewarming(
      tester,
      before: (world) => world.money.putPayLinks(
        sam.id,
        const PayLinks(venmo: 'sam-v', cashApp: r'$sam'),
      ),
    );
    await openTab(tester, strings.oneOffTabSettings);
    expect(
      find.text(
        strings.oneOffSettingsProfileDetail(
          'Sam',
          strings.listNext(strings.settlePayVenmo, strings.settlePayCashApp),
        ),
      ),
      findsOneWidget,
    );
  });

  testWidgets('Your profile opens with no group', (tester) async {
    await inHousewarming(tester, inGroup: false);
    await openTab(tester, strings.oneOffTabSettings);
    await tester.tap(find.text(strings.oneOffSettingsProfile));
    await tester.pumpAndSettle();
    expect(locationOf(tester), AppRoutes.youOn(AppRoutes.oneOffSettings));
    expect(find.text('Sam'), findsWidgets);
    expect(tester.takeException(), isNull);
  });
}
