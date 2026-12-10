// A group event with guests (Sprint 17, V2EventGuests): the host line says
// "<Group> + guests" after the host; an event for the group alone doesn't.
import 'package:flutter_test/flutter_test.dart';
import 'package:rounds/core/navigation/app_routes.dart';
import 'package:rounds/features/events/event_start.dart';

import '../../support/app_harness.dart';
import 'one_off_world.dart';

void main() {
  Future<void> openEvent(
    WidgetTester tester,
    OneOffWorld world, {
    required bool guestsOn,
  }) async {
    final id = world.events.addEvent(
      groupId: world.usuals,
      creatorId: jordan.id,
      title: 'Friendsgiving',
      start: StartsAt(testToday.add(const Duration(days: 2))),
      guestsOn: guestsOn,
    );
    await world.pump(tester);
    routerOf(tester).go(AppRoutes.eventOn(AppRoutes.events, id));
    await tester.pumpAndSettle();
  }

  final withGuests = strings.eventHostLineWithGuests(
    strings.eventHostedBy('Jordan'),
    strings.whosItForGroupAndGuests('The Usuals'),
  );

  testWidgets('the group plus guests says so under the host', (tester) async {
    await openEvent(tester, OneOffWorld(), guestsOn: true);
    expect(find.text(withGuests), findsOneWidget);
  });

  testWidgets('an event for the group alone names the host only', (
    tester,
  ) async {
    await openEvent(tester, OneOffWorld(), guestsOn: false);
    expect(find.text(withGuests), findsNothing);
    expect(find.text(strings.eventHostedBy('Jordan')), findsOneWidget);
  });

  testWidgets('the line holds on the smallest phone at the largest text', (
    tester,
  ) async {
    final world = OneOffWorld();
    final id = world.events.addEvent(
      groupId: world.usuals,
      creatorId: jordan.id,
      title: 'Friendsgiving',
      start: StartsAt(testToday.add(const Duration(days: 2))),
      guestsOn: true,
    );
    await world.pump(tester, phone: smallestPhone, textScale: largestTextScale);
    routerOf(tester).go(AppRoutes.eventOn(AppRoutes.events, id));
    await tester.pumpAndSettle();
    expect(find.text(withGuests), findsOneWidget);
    expect(tester.takeException(), isNull);
  });
}
