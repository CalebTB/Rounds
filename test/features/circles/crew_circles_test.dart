// Circles on the Crew tab (V2CircleCrew, Sprint 16.5): the circles you're
// in as tiles, two per row, above Members, then New circle; none of the
// circles you aren't in; and each tile's and New circle's way in.
import 'package:flutter_test/flutter_test.dart';
import 'package:rounds/core/widgets/widgets.dart';
import 'package:rounds/features/circles/circle_form_screen.dart';
import 'package:rounds/features/circles/circle_screen.dart';
import 'package:rounds/features/circles/circle_tile.dart';
import 'package:rounds/features/circles/crew_circles.dart';

import '../../support/app_harness.dart';
import '../../support/reachable.dart';
import '../../support/real_font.dart';
import '../crew/crew_test_kit.dart';
import 'circles_test_kit.dart';

void main() {
  testWidgets('shows the circles you are in, with how many are in each, '
      'then New circle', (tester) async {
    final world = CircleWorld();
    await world.pump(tester);
    await openCrew(tester);

    final tiles = onCrew(find.byType(CircleTile));
    expect(tiles, findsNWidgets(2));
    expect(onCrew(find.text('Climbers')), findsOneWidget);
    expect(onCrew(find.text('4 people')), findsOneWidget);
    expect(onCrew(find.text('Book club')), findsOneWidget);
    expect(onCrew(find.text('3 people')), findsOneWidget);
    expect(onCrew(find.text('Quiet ones')), findsNothing);
    expect(
      onCrew(find.widgetWithText(AppAddTile, strings.circleNew)),
      findsOneWidget,
    );
  });

  testWidgets('Circles sits above Members', (tester) async {
    await CircleWorld().pump(tester);
    await openCrew(tester);

    final circles = tester.getTopLeft(
      onCrew(find.text(strings.circlesHeading)),
    );
    final members = tester.getTopLeft(
      onCrew(find.text(strings.crewMembersHeading)),
    );
    expect(circles.dy, lessThan(members.dy));
  });

  testWidgets('with no circles, the section is just New circle', (
    tester,
  ) async {
    final world = CircleWorld();
    world.circles.circles.clear();
    await world.pump(tester);
    await openCrew(tester);

    expect(onCrew(find.byType(CrewCircles)), findsOneWidget);
    expect(onCrew(find.byType(CircleTile)), findsNothing);
    expect(onCrew(find.text(strings.circleNew)), findsOneWidget);
  });

  testWidgets('a circle tile is as tall as New circle, its name over its '
      'count, with no faces (Caleb, Dec 14)', (tester) async {
    await CircleWorld().pump(tester);
    await openCrew(tester);

    final newCircle = tester.getSize(onCrew(find.byType(AppAddTile)));
    for (final tile in tester.widgetList(onCrew(find.byType(CircleTile)))) {
      expect(tester.getSize(find.byWidget(tile)).height, newCircle.height);
    }
    expect(
      find.descendant(
        of: onCrew(find.byType(CircleTile)),
        matching: find.byType(AppAvatarStack),
      ),
      findsNothing,
    );
  });

  testWidgets('a tile opens its circle, inside the Crew tab', (tester) async {
    await CircleWorld().pump(tester);
    await openCrew(tester);

    // The crew chat card (Chat piece 2) sits above the circles.
    await tester.ensureVisible(onCrew(find.text('Climbers')));
    await tester.pumpAndSettle();
    await tester.tap(onCrew(find.text('Climbers')));
    await tester.pumpAndSettle();

    expect(find.byType(CircleScreen), findsOneWidget);
    expect(find.byType(AppTabBar), findsOneWidget);
  });

  testWidgets('New circle opens the form, over the tabs', (tester) async {
    await CircleWorld().pump(tester);
    await openCrew(tester);

    await tester.ensureVisible(onCrew(find.text(strings.circleNew)));
    await tester.pumpAndSettle();
    await tester.tap(onCrew(find.text(strings.circleNew)));
    await tester.pumpAndSettle();

    expect(find.byType(CircleFormScreen), findsOneWidget);
    expect(find.text(strings.circleFormNewTitle), findsOneWidget);
  });

  testWidgets('a circle that fails to load shows the error state, and Try '
      'again reads it', (tester) async {
    final world = CircleWorld();
    world.circles.failure = Exception('offline');
    await world.pump(tester);
    await openCrew(tester);

    expect(find.text(strings.crewLoadFailedTitle), findsOneWidget);
    world.circles.failure = null;
    await tester.tap(button(strings.errorStateTryAgain));
    await tester.pumpAndSettle();
    expect(onCrew(find.text('Climbers')), findsOneWidget);
  });

  group('sizes', () {
    setUpAll(() async {
      await loadRoboto();
      await loadRobotoAsIphoneFont();
    });
    for (final phone in [smallestPhone, largestPhone]) {
      for (final scale in phoneTextScales) {
        testWidgets('Circles holds on the ${phone.name} at ${scale}x text', (
          tester,
        ) async {
          await CircleWorld().pump(tester, phone: phone, textScale: scale);
          await openCrew(tester);
          for (final words in ['Climbers', 'Book club', '4 people']) {
            await expectReachable(
              tester,
              onCrew(find.text(words)),
              tappable: false,
            );
          }
          await expectReachable(tester, onCrew(find.text(strings.circleNew)));
          expectNoBrokenWords(tester);
          expect(tester.takeException(), isNull);
        });
      }
    }
  });
}
