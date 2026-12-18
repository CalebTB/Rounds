// bday-1, the join: signing (Part C) sits under the plan page (Part B) in
// every place the plan opens from, so the Group card row and the last
// call's Sign the card each reach it, and Back returns to what opened it.
// Done when 3 and 4, on the joined app with fakes.
import 'package:flutter_test/flutter_test.dart';
import 'package:rounds/core/clock/calendar_day.dart';
import 'package:rounds/core/navigation/app_routes.dart';
import 'package:rounds/features/birthday/birthday_models.dart';
import 'package:rounds/features/birthday/plan/birthday_plan_screen.dart';
import 'package:rounds/features/birthday/plan/group_card_row.dart';
import 'package:rounds/features/birthday/sign/birthday_sign_screen.dart';
import 'package:rounds/features/crew/crew_birthday_card.dart';

import '../../../support/app_harness.dart';
import '../../../support/router_path.dart';
import '../../crew/crew_test_kit.dart';
import '../../home/home_support.dart';
import '../friends/friends_before_the_day_test.dart'
    show onPlan, openJordan, tapButton;
import '../friends/friends_world.dart';

/// [finder] on the sign page only.
Finder onSign(Finder finder) =>
    find.descendant(of: find.byType(BirthdaySignScreen), matching: finder);

Future<void> tapGroupCardRow(WidgetTester tester) async {
  final row = onPlan(find.byType(GroupCardRow)).hitTestable();
  await tester.ensureVisible(row);
  await tester.pumpAndSettle();
  await tester.tap(row);
  await tester.pumpAndSettle();
}

/// Back from the sign page, which names the plan.
Future<void> backToPlan(WidgetTester tester) async {
  await tester.tap(onSign(find.text('Jordan’s birthday')).first);
  await tester.pumpAndSettle();
}

void main() {
  testWidgets('from Home: Open the birthday plan, then the Group card row '
      'opens signing, and Back returns to the plan', (tester) async {
    final world = friendsWorld();
    final plan = jordanPlan(world.groupId);
    putPlan(world, plan, home: HeadsUp(plan));
    await pumpFriends(tester, world);

    await tapButton(tester, strings.birthdayOpenPlan);
    await tapGroupCardRow(tester);
    expect(
      routerPath(tester),
      AppRoutes.birthdaySign(AppRoutes.home, jordanPlanId),
    );
    expect(onSign(find.text('Sign Jordan’s card')), findsOneWidget);

    await backToPlan(tester);
    expect(
      routerPath(tester),
      AppRoutes.birthdayPlan(AppRoutes.home, jordanPlanId),
    );
    expect(find.byType(BirthdayPlanScreen), findsOneWidget);
  });

  testWidgets('the day before, the last call’s Sign the card opens signing '
      'over Home', (tester) async {
    final world = friendsWorld(today: const CalendarDay(2026, 12, 14));
    final plan = jordanPlan(world.groupId, signedCount: 2);
    putPlan(world, plan, home: LastCall(plan, signers: const []));
    await pumpFriends(tester, world);

    await tapButton(tester, strings.birthdaySignCard);
    expect(
      routerPath(tester),
      AppRoutes.birthdaySign(AppRoutes.home, jordanPlanId),
    );
    expect(find.byType(BirthdaySignScreen), findsOneWidget);
  });

  testWidgets('from the Crew tile: the plan, then signing, in Crew', (
    tester,
  ) async {
    final world = friendsWorld();
    putPlan(world, jordanPlan(world.groupId));
    await pumpFriends(tester, world);
    await openCrew(tester);

    await tester.tap(
      onCrew(
        find.ancestor(
          of: find.text('Jordan'),
          matching: find.byType(CrewBirthdayCard),
        ),
      ),
    );
    await tester.pumpAndSettle();
    await tapGroupCardRow(tester);
    expect(
      routerPath(tester),
      AppRoutes.birthdaySign(AppRoutes.crew, jordanPlanId),
    );
    await backToPlan(tester);
    expect(
      routerPath(tester),
      AppRoutes.birthdayPlan(AppRoutes.crew, jordanPlanId),
    );
  });

  testWidgets('from a friend’s profile: signing is pushed over their plan '
      'in Crew, and Back returns to the plan under their profile', (
    tester,
  ) async {
    final world = friendsWorld();
    putPlan(world, jordanPlan(world.groupId));
    await pumpFriends(tester, world);
    await openCrew(tester);
    await openJordan(tester);

    await tapButton(tester, strings.birthdayOpenPlan);
    await tapGroupCardRow(tester);
    final member = AppRoutes.crewMember(jordan.id);
    expect(
      routerPath(tester),
      AppRoutes.birthdaySign(AppRoutes.crew, jordanPlanId),
    );
    await backToPlan(tester);
    expect(routerPath(tester), AppRoutes.birthdayPlan(member, jordanPlanId));
  });
}
