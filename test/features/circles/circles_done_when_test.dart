// Sprint 16.5 "Done when", the app's half where the other tests don't reach:
// who sees a new circle of three on the Crew tab, who sees Edit, and what
// someone taken out of a circle sees. The server's half is in
// supabase/tests/circles_test.sql.
import 'package:flutter_test/flutter_test.dart';
import 'package:rounds/core/auth/stand_in/test_people.dart';
import 'package:rounds/core/navigation/app_routes.dart';
import 'package:rounds/features/circles/circle.dart';
import 'package:rounds/features/circles/circle_tile.dart';

import '../../support/app_harness.dart';
import '../crew/crew_test_kit.dart';
import 'circles_test_kit.dart';

/// Sam takes [personId] out of Climbers, as the server would.
void takeOut(CircleWorld world, String personId) {
  final list = world.circles.circles[world.groupId]!;
  final at = list.indexWhere((c) => c.id == world.climbers);
  final was = list[at];
  list[at] = Circle(
    id: was.id,
    name: was.name,
    creatorId: was.creatorId,
    memberIds: [
      for (final id in was.memberIds)
        if (id != personId) id,
    ],
  );
}

void main() {
  group('a circle of three on the Crew tab', () {
    for (final person in testPeople) {
      testWidgets('${person.firstName} sees "Runners" only if in it', (
        tester,
      ) async {
        final world = CircleWorld(as: person);
        // Sam made Runners with Jordan and one more: three people.
        world.circles.addCircle(
          groupId: world.groupId,
          name: 'Runners',
          creatorId: sam.id,
          memberIds: [jordan.id, testPeople[2].id],
        );
        await world.pump(tester);
        await openCrew(tester);

        final inIt = {sam.id, jordan.id, testPeople[2].id}.contains(person.id);
        expect(
          onCrew(find.text('Runners')),
          inIt ? findsOneWidget : findsNothing,
        );
        if (inIt) expect(onCrew(find.text('3 people')), findsWidgets);
      });
    }
  });

  group('Edit on a circle', () {
    // Climbers is Sam's, with Jordan and two more.
    for (final person in [jordan, testPeople[2], testPeople[3]]) {
      testWidgets('is not shown to ${person.firstName}, who is only in it', (
        tester,
      ) async {
        final world = CircleWorld(as: person);
        await world.pump(tester);
        await goTo(tester, AppRoutes.crewCircle(world.climbers));

        expect(find.text('Climbers'), findsWidgets);
        expect(find.text(strings.circleEdit), findsNothing);
      });
    }
  });

  group('someone taken out of a circle', () {
    testWidgets('no longer has its tile on Crew', (
      tester,
    ) async {
      final world = CircleWorld(as: jordan);
      takeOut(world, jordan.id);
      await world.pump(tester);
      await openCrew(tester);

      expect(onCrew(find.text('Climbers')), findsNothing);
      expect(onCrew(find.byType(CircleTile)), findsOneWidget);
      expect(onCrew(find.text('Book club')), findsOneWidget);
    });

    testWidgets('finds its screen gone, with the way back to Crew', (
      tester,
    ) async {
      final world = CircleWorld(as: jordan);
      takeOut(world, jordan.id);
      await world.pump(tester);
      await goTo(tester, AppRoutes.crewCircle(world.climbers));

      expect(find.text('Climbers'), findsNothing);
      expect(find.text(strings.circleGoneTitle), findsOneWidget);
    });
  });
}
