// Do it again on a circle's event (Sprint 16.7, from 16.5's rough edges):
// New event opens on that circle, not the group, with the past event's
// words; a plain group event still opens on the group.
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';
import 'package:rounds/core/navigation/app_routes.dart';
import 'package:rounds/core/widgets/widgets.dart';
import 'package:rounds/features/event_form/new_event_screen.dart';
import 'package:rounds/features/events/event_start.dart';

import '../../support/app_harness.dart';
import 'circles_test_kit.dart';

Future<void> doItAgainOn(WidgetTester tester, String eventId) async {
  GoRouter.of(
    tester.element(find.byType(AppTabBar)),
  ).go(AppRoutes.eventOn(AppRoutes.events, eventId));
  await tester.pumpAndSettle();
  final button = find.text(strings.pastEventDoItAgain);
  await tester.ensureVisible(button);
  await tester.tap(button);
  await tester.pumpAndSettle();
}

void main() {
  testWidgets('Do it again on a circle event opens New event on the circle', (
    tester,
  ) async {
    final world = CircleWorld();
    final past = world.events.addEvent(
      groupId: world.groupId,
      creatorId: sam.id,
      title: 'Last climb',
      start: StartsAt(testToday.subtract(const Duration(days: 7))),
      circleId: world.climbers,
    );
    await world.pump(tester);
    await doItAgainOn(tester, past);

    final screen = tester.widget<NewEventScreen>(find.byType(NewEventScreen));
    expect(screen.circleId, world.climbers);
    expect(screen.copyOf?.title, 'Last climb');
    expect(find.text(strings.whosItForSendTo('Climbers')), findsWidgets);
  });

  testWidgets('Do it again on a group event still opens on the group', (
    tester,
  ) async {
    final world = CircleWorld();
    final past = world.events.addEvent(
      groupId: world.groupId,
      creatorId: sam.id,
      title: 'Old trivia',
      start: StartsAt(testToday.subtract(const Duration(days: 7))),
    );
    await world.pump(tester);
    await doItAgainOn(tester, past);

    final screen = tester.widget<NewEventScreen>(find.byType(NewEventScreen));
    expect(screen.circleId, isNull);
    expect(screen.copyOf?.title, 'Old trivia');
  });
}
