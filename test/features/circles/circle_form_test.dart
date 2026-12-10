// New circle and Edit circle (V2CircleNew, Sprint 16.5): full screen over
// the tabs with Cancel; a name and someone picked before Create; you are
// never on the list; Create opens the new circle; a refused save says why;
// Edit starts filled in and saves; Delete circle asks first, then goes
// back to Crew (not drawn).
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:rounds/core/auth/stand_in/test_people.dart';
import 'package:rounds/core/navigation/app_routes.dart';
import 'package:rounds/core/theme/theme.dart';
import 'package:rounds/core/widgets/widgets.dart';
import 'package:rounds/features/circles/circle_failure.dart';
import 'package:rounds/features/circles/circle_form_screen.dart';
import 'package:rounds/features/circles/circle_screen.dart';
import 'package:rounds/features/crew/crew_screen.dart';

import '../../support/app_harness.dart';
import '../../support/reachable.dart';
import '../../support/real_font.dart';
import 'circles_test_kit.dart';

Finder onForm(Finder finder) =>
    find.descendant(of: find.byType(CircleFormScreen), matching: finder);

/// The form's main button, [label].
AppButton mainButton(WidgetTester tester, String label) => tester
    .widget<AppButton>(onForm(find.widgetWithText(AppButton, label)).first);

Finder personTile(String name) =>
    onForm(find.widgetWithText(AppPersonTile, name));

void main() {
  testWidgets('Create circle waits for a name and someone picked', (
    tester,
  ) async {
    await CircleWorld().pump(tester);
    await pushTo(tester, AppRoutes.newCircle);

    expect(onForm(find.text(strings.circleFormNewTitle)), findsOneWidget);
    expect(onForm(find.text(strings.circleFormCancel)), findsOneWidget);
    expect(find.byType(AppTabBar).hitTestable(), findsNothing);
    expect(mainButton(tester, strings.circleFormCreate).onPressed, isNull);
    expect(
      onForm(find.text(strings.circleFormWho(0).toUpperCase())),
      findsOneWidget,
    );

    await tester.enterText(onForm(find.byType(EditableText)), 'Climbers');
    await tester.pump();
    expect(mainButton(tester, strings.circleFormCreate).onPressed, isNull);

    await tester.tap(personTile(jordan.firstName));
    await tester.pump();
    expect(
      onForm(find.text(strings.circleFormWho(1).toUpperCase())),
      findsOneWidget,
    );
    expect(mainButton(tester, strings.circleFormCreate).onPressed, isNotNull);
  });

  testWidgets('the circle name stops at circle_name_max_length (16.7)', (
    tester,
  ) async {
    await CircleWorld().pump(tester);
    await pushTo(tester, AppRoutes.newCircle);

    final field = onForm(find.byType(AppTextField));
    // FakeLimitsRepository's circle name limit.
    expect(tester.widget<AppTextField>(field).maxLength, 40);
    await tester.enterText(onForm(find.byType(EditableText)), 'a' * 41);
    await tester.pump();
    expect(
      tester.widget<EditableText>(onForm(find.byType(EditableText)))
          .controller
          .text,
      'a' * 40,
    );
  });

  testWidgets('lists everyone else in the group, never you, and says the '
      'rest of the group is not told', (tester) async {
    await CircleWorld().pump(tester);
    await pushTo(tester, AppRoutes.newCircle);

    expect(onForm(find.byType(AppPersonTile)), findsNWidgets(6));
    expect(personTile(sam.firstName), findsNothing);
    expect(personTile(strings.crewYou), findsNothing);
    expect(
      onForm(find.text(strings.circleFormNote('The Usuals'))),
      findsOneWidget,
    );
    expect(onForm(find.text(strings.circleFormDelete)), findsNothing);
  });

  testWidgets('Create makes the circle with who is picked, and opens it', (
    tester,
  ) async {
    final world = CircleWorld();
    world.circles.circles.clear();
    await world.pump(tester);
    await pushTo(tester, AppRoutes.newCircle);

    await tester.enterText(onForm(find.byType(EditableText)), 'Runners');
    await tester.tap(personTile(jordan.firstName));
    await tester.tap(personTile(testPeople[2].firstName));
    await tester.pump();
    await tester.tap(onForm(find.text(strings.circleFormCreate)).first);
    await tester.pumpAndSettle();

    final made = world.circles.circles[world.groupId]!.single;
    expect(made.name, 'Runners');
    expect(made.creatorId, sam.id);
    expect(made.memberIds.toSet(), {sam.id, jordan.id, testPeople[2].id});
    expect(find.byType(CircleFormScreen), findsNothing);
    expect(
      find.descendant(
        of: find.byType(CircleScreen),
        matching: find.text('Runners'),
      ),
      findsOneWidget,
    );
  });

  testWidgets('a refused create says why, and keeps the form', (tester) async {
    final world = CircleWorld();
    await world.pump(tester);
    await pushTo(tester, AppRoutes.newCircle);
    world.circles.failure = const CircleFailure(CircleProblem.memberGone);

    await tester.enterText(onForm(find.byType(EditableText)), 'Runners');
    await tester.tap(personTile(jordan.firstName));
    await tester.pump();
    await tester.tap(onForm(find.text(strings.circleFormCreate)).first);
    await tester.pumpAndSettle();

    expect(find.text(strings.circleProblemMemberGone), findsOneWidget);
    expect(find.byType(CircleFormScreen), findsOneWidget);
  });

  testWidgets('Edit starts filled in, and Save changes the circle', (
    tester,
  ) async {
    final world = CircleWorld();
    await world.pump(tester);
    await goTo(tester, AppRoutes.crewCircle(world.climbers));
    await tester.tap(find.text(strings.circleEdit));
    await tester.pumpAndSettle();

    expect(onForm(find.text(strings.circleFormEditTitle)), findsOneWidget);
    expect(onForm(find.text('Climbers')), findsOneWidget);
    expect(
      onForm(find.text(strings.circleFormWho(3).toUpperCase())),
      findsOneWidget,
    );

    await tester.enterText(onForm(find.byType(EditableText)), 'Climbing');
    await tester.tap(personTile(testPeople[3].firstName));
    await tester.pump();
    await tester.tap(onForm(find.text(strings.circleFormSave)).first);
    await tester.pumpAndSettle();

    final saved = world.circles.circle(world.climbers)!;
    expect(saved.name, 'Climbing');
    expect(saved.memberIds, isNot(contains(testPeople[3].id)));
    expect(find.byType(CircleFormScreen), findsNothing);
    expect(
      find.descendant(
        of: find.byType(CircleScreen),
        matching: find.text('Climbing'),
      ),
      findsOneWidget,
    );
  });

  testWidgets('Delete circle asks first; Keep it leaves it', (tester) async {
    final world = CircleWorld();
    await world.pump(tester);
    await pushTo(tester, AppRoutes.editCircle(world.climbers));

    await tester.ensureVisible(onForm(find.text(strings.circleFormDelete)));
    await tester.pumpAndSettle();
    await tester.tap(onForm(find.text(strings.circleFormDelete)));
    await tester.pumpAndSettle();
    expect(find.text(strings.circleDeleteTitle), findsOneWidget);
    expect(find.text(strings.circleDeleteNote), findsOneWidget);

    await tester.tap(find.text(strings.circleDeleteKeep).first);
    await tester.pumpAndSettle();
    expect(world.circles.circle(world.climbers), isNotNull);
    expect(find.byType(CircleFormScreen), findsOneWidget);
  });

  testWidgets('Delete takes the circle away and goes back to Crew', (
    tester,
  ) async {
    final world = CircleWorld();
    await world.pump(tester);
    await goTo(tester, AppRoutes.crewCircle(world.climbers));
    await tester.tap(find.text(strings.circleEdit));
    await tester.pumpAndSettle();

    await tester.ensureVisible(onForm(find.text(strings.circleFormDelete)));
    await tester.pumpAndSettle();
    await tester.tap(onForm(find.text(strings.circleFormDelete)));
    await tester.pumpAndSettle();
    await tester.tap(find.text(strings.circleDeleteConfirm).first);
    // The confirm toast lives a few seconds, so look before it goes.
    for (var i = 0; i < 4; i++) {
      await tester.pump(AppDurations.durationBase);
    }
    expect(find.text(strings.circleDeleted), findsOneWidget);
    await tester.pumpAndSettle();

    expect(world.circles.circle(world.climbers), isNull);
    expect(find.byType(CircleFormScreen), findsNothing);
    expect(find.byType(CircleScreen), findsNothing);
    expect(find.byType(CrewScreen).hitTestable(), findsOneWidget);
    expect(find.text('Climbers'), findsNothing);
  });

  testWidgets('Edit of a circle someone else started shows the way back', (
    tester,
  ) async {
    final world = CircleWorld();
    await world.pump(tester);
    await pushTo(tester, AppRoutes.editCircle(world.bookClub));

    expect(onForm(find.text(strings.circleGoneTitle)), findsOneWidget);
  });

  group('sizes', () {
    setUpAll(() async {
      await loadRoboto();
      await loadRobotoAsIphoneFont();
    });
    for (final phone in [smallestPhone, largestPhone]) {
      for (final scale in phoneTextScales) {
        testWidgets('Edit circle holds on the ${phone.name} at ${scale}x '
            'text', (tester) async {
          final world = CircleWorld();
          await world.pump(tester, phone: phone, textScale: scale);
          await pushTo(tester, AppRoutes.editCircle(world.climbers));

          for (final person in testPeople.skip(1)) {
            await expectReachable(
              tester,
              personTile(person.firstName),
              tappable: false,
            );
          }
          await expectReachable(
            tester,
            onForm(find.text(strings.circleFormNote('The Usuals'))),
            tappable: false,
          );
          await expectReachable(
            tester,
            onForm(find.text(strings.circleFormDelete)),
          );
          expectNoBrokenWords(tester);
          expect(tester.takeException(), isNull);
        });
      }
    }
  });
}
