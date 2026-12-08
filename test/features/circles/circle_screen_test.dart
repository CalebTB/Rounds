// A circle (V2Circle, Sprint 16.5): pushed inside the Crew tab with back
// to Crew; its name, who can see it, everyone in it with you first and
// "Started it" under whoever started it; its own events under Coming up;
// New event for it; Edit for whoever started it only; and its loading,
// failed and gone states.
import 'dart:async';

import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';
import 'package:rounds/core/navigation/app_routes.dart';
import 'package:rounds/core/theme/theme.dart';
import 'package:rounds/core/widgets/widgets.dart';
import 'package:rounds/features/circles/circle_form_screen.dart';
import 'package:rounds/features/circles/circle_member_tile.dart';
import 'package:rounds/features/circles/circle_screen.dart';
import 'package:rounds/features/circles/circle_skeleton.dart';
import 'package:rounds/features/crew/crew_screen.dart';
import 'package:rounds/features/event/event_screen.dart';
import 'package:rounds/features/event_form/new_event_screen.dart';
import 'package:rounds/features/events/event_card.dart';

import '../../support/app_harness.dart';
import '../../support/reachable.dart';
import '../../support/real_font.dart';
import 'circles_test_kit.dart';

Finder onCircle(Finder finder) =>
    find.descendant(of: find.byType(CircleScreen), matching: finder);

/// The circle's own words, under its name, as a list.
List<String> memberTitles(WidgetTester tester) => [
  for (final tile in tester.widgetList<CircleMemberTile>(
    onCircle(find.byType(CircleMemberTile)),
  ))
    tile.title,
];

void main() {
  testWidgets('names the circle, who can see it, and everyone in it, you '
      'first and Started it under its creator', (tester) async {
    final world = CircleWorld();
    await world.pump(tester);
    await goTo(tester, AppRoutes.crewCircle(world.climbers));

    expect(onCircle(find.text('Climbers')), findsOneWidget);
    expect(
      onCircle(find.text(strings.circleIntro(4, 'The Usuals'))),
      findsOneWidget,
    );
    expect(
      onCircle(find.text(strings.circleMembersHeading(4).toUpperCase())),
      findsOneWidget,
    );
    final titles = memberTitles(tester);
    expect(titles.first, strings.crewYou);
    expect(titles, hasLength(4));
    final you = tester.widget<CircleMemberTile>(
      onCircle(find.byType(CircleMemberTile)).first,
    );
    expect(you.note, strings.circleStartedIt);
    expect(onCircle(find.text(strings.circleStartedIt)), findsOneWidget);
    // Back reads Crew, inside the tab.
    expect(onCircle(find.text(strings.tabCrew)), findsOneWidget);
    expect(find.byType(AppTabBar), findsOneWidget);
  });

  testWidgets('Coming up shows only its own events, and a card opens the '
      'event inside Crew', (tester) async {
    final world = CircleWorld();
    await world.pump(tester);
    await goTo(tester, AppRoutes.crewCircle(world.climbers));

    expect(onCircle(find.byType(EventCard)), findsOneWidget);
    expect(onCircle(find.text('Bouldering')), findsOneWidget);
    expect(onCircle(find.text('Trivia night')), findsNothing);

    await tester.tap(onCircle(find.text('Bouldering')));
    await tester.pumpAndSettle();
    expect(find.byType(EventScreen), findsOneWidget);
    expect(find.byType(AppTabBar), findsOneWidget);
  });

  testWidgets('a circle with nothing coming up says so', (tester) async {
    final world = CircleWorld();
    await world.pump(tester);
    await goTo(tester, AppRoutes.crewCircle(world.bookClub));

    expect(onCircle(find.byType(EventCard)), findsNothing);
    expect(onCircle(find.text(strings.circleNothingComingUp)), findsOneWidget);
  });

  testWidgets('New event for it opens Create event for the circle', (
    tester,
  ) async {
    final world = CircleWorld();
    await world.pump(tester);
    await goTo(tester, AppRoutes.crewCircle(world.climbers));

    await tester.tap(
      onCircle(find.text(strings.circleNewEventFor('Climbers'))),
    );
    await tester.pumpAndSettle();

    final form = find.byType(NewEventScreen);
    expect(form, findsOneWidget);
    expect(
      GoRouterState.of(tester.element(form)).uri.queryParameters['circle'],
      world.climbers,
    );
  });

  testWidgets('Edit shows for whoever started it, and opens Edit circle', (
    tester,
  ) async {
    final world = CircleWorld();
    await world.pump(tester);
    await goTo(tester, AppRoutes.crewCircle(world.climbers));

    await tester.tap(onCircle(find.text(strings.circleEdit)));
    await tester.pumpAndSettle();
    expect(find.byType(CircleFormScreen), findsOneWidget);
    expect(find.text(strings.circleFormEditTitle), findsOneWidget);
  });

  testWidgets('no Edit in a circle someone else started', (tester) async {
    final world = CircleWorld();
    await world.pump(tester);
    await goTo(tester, AppRoutes.crewCircle(world.bookClub));

    expect(onCircle(find.text('Book club')), findsOneWidget);
    expect(onCircle(find.text(strings.circleEdit)), findsNothing);
  });

  testWidgets('shows the skeleton while it loads', (tester) async {
    final world = CircleWorld();
    await world.pump(tester);
    world.circles.hold = Completer<void>();
    await openFromCrew(tester, world);

    expect(onCircle(find.byType(CircleSkeleton)), findsOneWidget);
    world.circles.hold!.complete();
    await tester.pumpAndSettle();
    expect(onCircle(find.text('Climbers')), findsOneWidget);
  });

  testWidgets('a failed load shows the error state, and Try again reads it', (
    tester,
  ) async {
    final world = CircleWorld();
    await world.pump(tester);
    world.circles.failure = Exception('offline');
    await goTo(tester, AppRoutes.crewCircle(world.climbers));

    expect(onCircle(find.text(strings.circleLoadFailedTitle)), findsOneWidget);
    world.circles.failure = null;
    await tester.tap(onCircle(find.text(strings.errorStateTryAgain)).first);
    await tester.pumpAndSettle();
    expect(onCircle(find.text('Climbers')), findsOneWidget);
  });

  testWidgets('a circle that has gone shows the way back to Crew', (
    tester,
  ) async {
    final world = CircleWorld();
    await world.pump(tester);
    await goTo(tester, AppRoutes.crewCircle('circle-gone'));

    expect(onCircle(find.text(strings.circleGoneTitle)), findsOneWidget);
    await tester.tap(
      onCircle(find.text(strings.circleGoneBack(strings.tabCrew))).first,
    );
    await tester.pumpAndSettle();
    expect(find.byType(CircleScreen), findsNothing);
    expect(find.byType(CrewScreen).hitTestable(), findsOneWidget);
  });

  group('sizes', () {
    setUpAll(() async {
      await loadRoboto();
      await loadRobotoAsIphoneFont();
    });
    for (final phone in [smallestPhone, largestPhone]) {
      for (final scale in phoneTextScales) {
        testWidgets('holds on the ${phone.name} at ${scale}x text', (
          tester,
        ) async {
          final world = CircleWorld();
          await world.pump(tester, phone: phone, textScale: scale);
          await goTo(tester, AppRoutes.crewCircle(world.climbers));

          for (final words in [
            'Climbers',
            strings.circleStartedIt,
            'Bouldering',
          ]) {
            await expectReachable(
              tester,
              onCircle(find.text(words)),
              tappable: false,
            );
          }
          await expectReachable(
            tester,
            onCircle(find.text(strings.circleNewEventFor('Climbers'))).first,
          );
          expectNoBrokenWords(tester);
          expect(tester.takeException(), isNull);
        });
      }
    }
  });
}

/// Opens Climbers from its tile on the Crew tab, without settling, so a
/// held read is caught loading.
Future<void> openFromCrew(WidgetTester tester, CircleWorld world) async {
  GoRouter.of(
    tester.element(find.byType(AppTabBar)),
  ).go(AppRoutes.crewCircle(world.climbers));
  // Past the push and the skeleton's quiet start.
  await tester.pump();
  await tester.pump(AppDurations.durationSlow);
  await tester.pump(LoadingTiming.quietFor);
}
