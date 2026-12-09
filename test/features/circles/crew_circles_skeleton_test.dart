// The Crew skeleton's circles (Sprint 16.7, from 16.5's rough edges): it
// holds as many circle tiles as the tab last showed for the group, so a
// group with circles doesn't push Members down when it lands.
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:rounds/core/widgets/widgets.dart';
import 'package:rounds/features/circles/circle_counts.dart';
import 'package:rounds/features/circles/circle_tile.dart';
import 'package:rounds/features/circles/crew_circles_skeleton.dart';
import 'package:rounds/features/crew/crew_screen.dart';

import '../../core/widgets/harness.dart';
import '../crew/crew_test_kit.dart';
import 'circles_test_kit.dart';

void main() {
  testWidgets('holds a tile for each circle, then New circle', (
    tester,
  ) async {
    await pumpComponent(tester, const CrewCirclesSkeleton(circles: 3));
    expect(find.byType(CircleTile, skipOffstage: false), findsNWidgets(3));
    expect(find.byType(AppAddTile, skipOffstage: false), findsOneWidget);
  });

  testWidgets('holds none before the tab has shown the group', (
    tester,
  ) async {
    await pumpComponent(tester, const CrewCirclesSkeleton());
    expect(find.byType(CircleTile, skipOffstage: false), findsNothing);
    expect(find.byType(AppAddTile, skipOffstage: false), findsOneWidget);
  });

  testWidgets('the Crew tab remembers how many circles it showed', (
    tester,
  ) async {
    final world = CircleWorld();
    await world.pump(tester);
    await openCrew(tester);

    final container = ProviderScope.containerOf(
      tester.element(find.byType(CrewScreen)),
    );
    // Sam is in Climbers and Book club, not Quiet ones.
    expect(container.read(circleCountsProvider)[world.groupId], 2);
  });

  test('a count is kept per group, and replaced', () {
    final container = ProviderContainer();
    addTearDown(container.dispose);
    final counts = container.read(circleCountsProvider.notifier);
    counts
      ..saw('a', 2)
      ..saw('b', 0)
      ..saw('a', 3);
    expect(container.read(circleCountsProvider), {'a': 3, 'b': 0});
  });
}
