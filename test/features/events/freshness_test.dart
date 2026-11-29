// Days don't go stale while the app stays open (decision 9): when the
// phone's day turns at midnight, and when the app comes back to the front,
// the Events tab and Home load again, with the fake clock and zone.
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:rounds/core/clock/clock_time.dart';
import 'package:rounds/features/home/up_next_card.dart';

import '../../support/fake_time_zone.dart';
import '../../support/real_font.dart';
import '../home/home_support.dart';
import 'events_support.dart';

/// Thirty seconds before midnight on Saturday, Nov 28, in Central.
DateTime lateSaturday() => FakeTimeZone.central
    .momentAt(saturday, const ClockTime(23, 59))
    .add(const Duration(seconds: 30));

EventsWorld world() {
  final w = EventsWorld.of(sam, [sam, jordan])
    ..add('Tonight', central(saturday, 20))
    ..add('Sunday brunch', central(december(1), 11));
  w.clock.current = lateSaturday();
  return w;
}

/// The phone's clock passes midnight, and the app's timer for it fires.
Future<void> passMidnight(WidgetTester tester, EventsWorld w) async {
  w.clock.current = w.clock.current.add(const Duration(seconds: 31));
  await tester.pump(const Duration(seconds: 31));
  await tester.pumpAndSettle();
}

void main() {
  setUpAll(loadRoboto);

  testWidgets('at midnight the Events tab drops the day that is over', (
    tester,
  ) async {
    final w = world();
    await w.openEvents(tester);
    expect(cardTitles(tester), ['Tonight', 'Sunday brunch']);

    await passMidnight(tester, w);
    expect(cardTitles(tester), ['Sunday brunch']);
  });

  testWidgets('at midnight Home\'s Up next moves on to the next event', (
    tester,
  ) async {
    final w = world();
    await w.pump(tester);
    expect(
      find.descendant(
        of: find.byType(UpNextCard),
        matching: find.text('Tonight'),
      ),
      findsOneWidget,
    );

    await passMidnight(tester, w);
    expect(
      find.descendant(
        of: find.byType(UpNextCard),
        matching: find.text('Sunday brunch'),
      ),
      findsOneWidget,
    );
  });

  testWidgets('nothing loads again before midnight', (tester) async {
    final w = world();
    await w.openEvents(tester);
    final asked = w.events.upcomingAsked.length;
    await tester.pump(const Duration(seconds: 20));
    await tester.pumpAndSettle();
    expect(w.events.upcomingAsked.length, asked);
  });

  testWidgets('coming back to the front, the Events tab shows an event made '
      'on another phone meanwhile', (tester) async {
    final w = world();
    await w.openEvents(tester);
    w.add('Made while away', central(december(2), 18));

    // To the background and back, through the states a phone passes.
    for (final state in [
      AppLifecycleState.inactive,
      AppLifecycleState.hidden,
      AppLifecycleState.paused,
      AppLifecycleState.hidden,
      AppLifecycleState.inactive,
      AppLifecycleState.resumed,
    ]) {
      tester.binding.handleAppLifecycleStateChanged(state);
      await tester.pump();
    }
    await tester.pumpAndSettle();

    expect(cardTitles(tester), ['Tonight', 'Sunday brunch', 'Made while away']);
  });
}
