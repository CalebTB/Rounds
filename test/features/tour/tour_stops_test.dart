// The tour's stops (tour-1, Part D; Builds 9 and 11, Done when 9 and 15):
// the nine picked in docs/tour-pick.md, their words inside the limits, and
// a layout check on each real stop through the real app on fakes (its
// anchor found, on screen, on its tab), standing in for a golden until the
// join's.
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:rounds/app.dart';
import 'package:rounds/core/navigation/app_routes.dart';
import 'package:rounds/core/navigation/app_tabs.dart';
import 'package:rounds/features/events/rsvp_response.dart';
import 'package:rounds/features/home/coming_up_card.dart';
import 'package:rounds/features/home/up_next_card.dart';
import 'package:rounds/features/tour/tour_anchor.dart';
import 'package:rounds/features/tour/tour_stop.dart';
import 'package:rounds/features/tour/tour_stops.dart';

import '../../support/app_harness.dart';
import '../events/events_support.dart';
import '../home/home_support.dart';

/// The app's container, as the tour reads it.
ProviderContainer containerOf(WidgetTester tester) =>
    ProviderScope.containerOf(tester.element(find.byType(App)));

/// The stops that show for whoever is signed in now, by id.
List<String> showing(WidgetTester tester) {
  final read = containerOf(tester).read;
  return [
    for (final stop in tourStops)
      if (stop.showsWhen(read)) stop.id,
  ];
}

/// Opens [path]'s tab from the tab bar, as the tour does.
Future<void> openTab(WidgetTester tester, String path) async {
  final tab = appTabs.firstWhere((tab) => tab.path == path);
  await tester.tap(tabBarLabel(tab.label(strings)));
  await tester.pumpAndSettle();
}

/// Where [stop]'s control is on show now, scrolled into view first as the
/// tour scrolls it; null when it isn't on screen.
Future<Rect?> placeOf(WidgetTester tester, TourStop stop) async {
  final anchors = containerOf(tester).read(tourAnchorsProvider);
  final found = anchors.find(stop.anchor);
  if (found == null) return null;
  await Scrollable.ensureVisible(found);
  await tester.pumpAndSettle();
  return anchors.placeOf(stop.anchor);
}

/// The screen, in points.
Rect screenOf(WidgetTester tester) =>
    Offset.zero & tester.view.physicalSize / tester.view.devicePixelRatio;

/// The Usuals as MvpHome draws them, joined by Sam: Friendsgiving as Up
/// next with Sam going, then Pizza + Mario Kart, going, and the Holiday
/// party still waiting on Sam under Coming up.
EventsWorld joinerWorld({bool upNextWaits = false}) {
  final world = EventsWorld.of(sam, [jordan, sam, alex, riley]);
  world
    ..add(
      'Friendsgiving',
      central(saturday, 17),
      host: jordan,
      answers: {if (!upNextWaits) sam: RsvpResponse.going},
    )
    ..add(
      'Pizza + Mario Kart',
      central(december(3), 19),
      host: jordan,
      answers: {sam: RsvpResponse.going},
    )
    ..add('Holiday party', central(december(12), 20), host: jordan);
  return world;
}

void main() {
  group('the list', () {
    test('the nine stops of the pick, in the order the eye travels', () {
      expect(tourStops.map((stop) => stop.id), [
        'groupSelector',
        'bell',
        'newEvent',
        'reply',
        'events',
        'crew',
        'crewChat',
        'circles',
        'money',
      ]);
      expect(tourStops.map((stop) => stop.anchor), [
        TourAnchorId.groupSelector,
        TourAnchorId.bell,
        TourAnchorId.newEvent,
        TourAnchorId.homeReply,
        TourAnchorId.tabEvents,
        TourAnchorId.tabCrew,
        TourAnchorId.crewChat,
        TourAnchorId.crewCircles,
        TourAnchorId.tabMoney,
      ]);
      expect(tourStops.map((stop) => stop.tab), [
        AppRoutes.home,
        AppRoutes.home,
        AppRoutes.home,
        AppRoutes.home,
        AppRoutes.events,
        AppRoutes.crew,
        AppRoutes.crew,
        AppRoutes.crew,
        AppRoutes.money,
      ]);
    });

    test('every anchor once, every tab one of the tabs, the cap kept and '
        'every word inside its limit (Done when 15)', () {
      expect(tourStops.map((stop) => stop.anchor).toSet(), hasLength(9));
      expect(tourStops.map((stop) => stop.id).toSet(), hasLength(9));
      final paths = appTabs.map((tab) => tab.path).toSet();
      for (final stop in tourStops) {
        expect(paths, contains(stop.tab), reason: stop.id);
        expect(stop.since, '1.6.0', reason: stop.id);
        expect(stop.onlyOn, isNull, reason: stop.id);
      }
      expect(overLimits(tourStops, strings), isEmpty);
    });

    test('the words are the boards’', () {
      expect(
        [for (final stop in tourStops) stop.title(strings)],
        [
          'Switch group',
          'Notifications',
          'New event',
          'Reply',
          'Events',
          'Crew',
          'Crew chat',
          'Circles',
          'Money',
        ],
      );
      expect(
        tourStops.last.line(strings),
        'See who owes who across every plan, and settle up.',
      );
    });
  });

  group('a starter alone in a new group (Done when 9)', () {
    testWidgets('sees six stops, and each is on screen on its tab', (
      tester,
    ) async {
      final world = EventsWorld.of(sam, [sam]);
      await world.pump(tester);
      expect(showing(tester), [
        'groupSelector',
        'bell',
        'newEvent',
        'events',
        'crew',
        'money',
      ]);
      for (final stop in tourStops) {
        await openTab(tester, stop.tab);
        final place = await placeOf(tester, stop);
        if (!showing(tester).contains(stop.id)) {
          expect(place, isNull, reason: '${stop.id} is left out');
          continue;
        }
        expect(place, isNotNull, reason: stop.id);
        expect(screenOf(tester).contains(place!.center), isTrue);
        expect(place.isEmpty, isFalse, reason: stop.id);
      }
    });
  });

  group('a joiner with a plan to answer (Done when 9)', () {
    for (final phone in [everydayPhone, smallestPhone, largestPhone]) {
      testWidgets('sees all nine, each on screen on its tab, on '
          '${phone.name}', (tester) async {
        await joinerWorld().pump(tester, phone: phone);
        expect(showing(tester), tourStops.map((stop) => stop.id));
        final screen = screenOf(tester);
        for (final stop in tourStops) {
          await openTab(tester, stop.tab);
          final place = await placeOf(tester, stop);
          expect(place, isNotNull, reason: stop.id);
          expect(place!.isEmpty, isFalse, reason: stop.id);
          expect(
            screen.intersect(place).height,
            moreOrLessEquals(place.height, epsilon: 0.5),
            reason: '${stop.id} is all on screen',
          );
        }
      });
    }

    testWidgets('Reply points at the first plan still waiting under Coming '
        'up, while Up next is answered (V2TourStopLow)', (tester) async {
      await joinerWorld().pump(tester);
      final anchor = find.byWidgetPredicate(
        (widget) => widget is TourAnchor && widget.id == TourAnchorId.homeReply,
      );
      expect(anchor, findsOneWidget);
      final card = find.ancestor(
        of: anchor,
        matching: find.byType(ComingUpCard),
      );
      expect(
        tester.widget<ComingUpCard>(card).summary.event.title,
        'Holiday party',
      );
      // It holds the card's three choices, not the whole card.
      expect(
        find.descendant(of: anchor, matching: find.text(strings.homeRsvpCant)),
        findsOneWidget,
      );
    });

    testWidgets('Reply points at Up next while Up next waits on you', (
      tester,
    ) async {
      await joinerWorld(upNextWaits: true).pump(tester);
      final anchor = find.byWidgetPredicate(
        (widget) => widget is TourAnchor && widget.id == TourAnchorId.homeReply,
      );
      expect(anchor, findsOneWidget);
      expect(
        find.ancestor(of: anchor, matching: find.byType(UpNextCard)),
        findsOneWidget,
      );
    });

    testWidgets('once you answer the last plan waiting, Reply is gone', (
      tester,
    ) async {
      await joinerWorld().pump(tester);
      final party = find.ancestor(
        of: find.text('Holiday party'),
        matching: find.byType(ComingUpCard),
      );
      await tester.tap(
        find.descendant(of: party, matching: find.text(strings.eventRsvpGoing)),
      );
      await tester.pumpAndSettle();
      expect(showing(tester), isNot(contains('reply')));
      expect(
        containerOf(
          tester,
        ).read(tourAnchorsProvider).find(TourAnchorId.homeReply),
        isNull,
      );
    });
  });
}
