// bday-1, Part B: friends before the day, on the whole app with fakes.
// Done when 3 (the Crew tile, the profile button and Home's card each open
// the plan), 5 (Home the day before), 11 (Home on the day) and 12 (the
// plan after the day), on the fake.
import 'dart:async';

import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';
import 'package:rounds/core/clock/calendar_day.dart';
import 'package:rounds/core/navigation/app_routes.dart';
import 'package:rounds/core/widgets/widgets.dart';
import 'package:rounds/features/birthday/birthday_models.dart';
import 'package:rounds/features/birthday/home/home_friend_today_card.dart';
import 'package:rounds/features/birthday/home/home_heads_up_card.dart';
import 'package:rounds/features/birthday/home/home_last_call_card.dart';
import 'package:rounds/features/birthday/plan/birthday_plan_screen.dart';
import 'package:rounds/features/birthday/plan/group_card_row.dart';
import 'package:rounds/features/crew/crew_birthday_card.dart';
import 'package:rounds/features/home/home_birthday_row.dart';
import 'package:rounds/features/member/member_screen.dart';

import '../../../support/app_harness.dart';
import '../../../support/fake_time_zone.dart';
import '../../../support/router_path.dart';
import '../../crew/crew_test_kit.dart';
import '../../home/home_support.dart';
import 'friends_world.dart';

/// [finder] on the plan page only.
Finder onPlan(Finder finder) =>
    find.descendant(of: find.byType(BirthdayPlanScreen), matching: finder);

/// Coming up's birthday row, if it is Jordan's.
Finder get jordanRow => find.descendant(
  of: find.byType(HomeBirthdayRow),
  matching: find.textContaining('Jordan'),
);

/// The back button's words on the plan page.
Finder planBack(String label) => onPlan(find.text(label));

/// Opens Jordan's profile from the Crew tab's member list.
Future<void> openJordan(WidgetTester tester) async {
  await tester.ensureVisible(rowFor('Jordan'));
  await tester.pumpAndSettle();
  await tester.tap(rowFor('Jordan'));
  await tester.pumpAndSettle();
}

Future<void> tapButton(
  WidgetTester tester,
  String label, {
  bool settle = true,
}) async {
  final target = find.widgetWithText(AppButton, label).hitTestable().first;
  await tester.ensureVisible(target);
  await tester.pumpAndSettle();
  await tester.tap(target);
  if (settle) {
    await tester.pumpAndSettle();
  } else {
    // The crew chat's loader never settles on these fakes.
    await tester.pump();
    await tester.pump(const Duration(seconds: 1));
  }
}

void main() {
  group('Home before the day (V2BdayHome)', () {
    testWidgets('a friend’s open plan has its card above Coming up, and '
        'Coming up leaves that birthday out', (tester) async {
      final world = friendsWorld();
      putPlan(
        world,
        jordanPlan(world.groupId),
        home: HeadsUp(jordanPlan(world.groupId)),
      );
      await pumpFriends(tester, world);

      final card = find.byType(HomeHeadsUpCard);
      expect(card, findsOneWidget);
      expect(
        find.descendant(
          of: card,
          matching: find.text('TUE, DEC 15 · IN 2 WEEKS'),
        ),
        findsOneWidget,
      );
      expect(
        find.descendant(of: card, matching: find.text('Jordan’s birthday')),
        findsOneWidget,
      );
      expect(
        find.descendant(
          of: card,
          matching: find.text(
            'Sign the card, look at the wishlist or chip in on a gift. '
            'Jordan can’t see any of it.',
          ),
        ),
        findsOneWidget,
      );
      // Above Coming up.
      expect(
        tester.getTopLeft(card).dy,
        lessThan(tester.getTopLeft(find.text(strings.homeComingUp)).dy),
      );
      expect(jordanRow, findsNothing);

      await tapButton(tester, strings.birthdayOpenPlan);
      expect(
        routerPath(tester),
        AppRoutes.birthdayPlan(AppRoutes.home, jordanPlanId),
      );
      expect(planBack(strings.tabHome), findsOneWidget);
      expect(onPlan(find.text('Jordan’s birthday')), findsOneWidget);
      expect(onPlan(find.text('Tuesday, Dec 15 · in 2 weeks')), findsOneWidget);
      expect(
        onPlan(
          find.text('Everyone in The Usuals can see this page except Jordan.'),
        ),
        findsOneWidget,
      );
      expect(onPlan(find.byType(GroupCardRow)), findsOneWidget);
      expect(
        onPlan(find.text('1 of 3 have signed. You haven’t yet.')),
        findsOneWidget,
      );
    });

    testWidgets('with no plan card, Coming up keeps the birthday row', (
      tester,
    ) async {
      final world = friendsWorld();
      await pumpFriends(tester, world);
      expect(find.byType(HomeHeadsUpCard), findsNothing);
      expect(find.byType(HomeBirthdayRow), findsOneWidget);
    });

    testWidgets('once you have signed, the card says so', (tester) async {
      final world = friendsWorld(today: const CalendarDay(2026, 12, 5));
      final plan = jordanPlan(world.groupId, signedCount: 2, youSigned: true);
      putPlan(world, plan, home: HeadsUp(plan));
      await pumpFriends(tester, world);
      expect(find.text('TUE, DEC 15 · IN 10 DAYS'), findsOneWidget);
      expect(
        find.text('You signed the card. Jordan can’t see any of it.'),
        findsOneWidget,
      );
    });
  });

  testWidgets('the day before, someone who hasn’t signed sees the last '
      'call (V2BdayHomeLast, Done when 5)', (tester) async {
    final world = friendsWorld(today: const CalendarDay(2026, 12, 14));
    final plan = jordanPlan(world.groupId, signedCount: 2);
    putPlan(
      world,
      plan,
      home: LastCall(
        plan,
        signers: [(id: alex.id, name: 'Alex'), (id: riley.id, name: 'Riley')],
      ),
    );
    await pumpFriends(tester, world);

    final card = find.byType(HomeLastCallCard);
    expect(card, findsOneWidget);
    Finder on(String words) =>
        find.descendant(of: card, matching: find.text(words));
    expect(on('TOMORROW · TUE, DEC 15'), findsOneWidget);
    expect(on('Jordan’s card goes out tomorrow'), findsOneWidget);
    expect(on('2 of 3 have signed. You haven’t yet.'), findsOneWidget);
    expect(
      find.descendant(of: card, matching: find.byType(AppAvatar)),
      findsNWidgets(2),
    );
    expect(
      find.descendant(
        of: card,
        matching: find.widgetWithText(AppButton, strings.birthdaySignCard),
      ),
      findsWidgets,
    );
    expect(jordanRow, findsNothing);

    await tapButton(tester, strings.birthdayOpenPlan);
    expect(
      routerPath(tester),
      AppRoutes.birthdayPlan(AppRoutes.home, jordanPlanId),
    );
    expect(onPlan(find.text('Tuesday, Dec 15 · tomorrow')), findsOneWidget);
  });

  group('Home on a friend’s birthday (V2BdayHomeToday, Done when 11)', () {
    testWidgets('the card went out and was opened, on this phone’s clock; '
        'Say happy birthday opens the crew chat', (tester) async {
      final world = friendsWorld(today: jordanBirthday);
      final sent = FakeTimeZone.central.momentAt(jordanBirthday);
      final plan = jordanPlan(
        world.groupId,
        signedCount: 3,
        youSigned: true,
        sentAt: sent,
        openedAt: sent.add(const Duration(hours: 9, minutes: 14)),
      );
      putPlan(world, plan, home: FriendToday(plan));
      await pumpFriends(tester, world);

      final card = find.byType(HomeFriendTodayCard);
      Finder on(String words) =>
          find.descendant(of: card, matching: find.text(words));
      expect(on('TODAY'), findsOneWidget);
      expect(on('Jordan’s birthday'), findsOneWidget);
      expect(
        on('The card went out with 3 messages. Jordan opened it at 9:14 AM.'),
        findsOneWidget,
      );
      expect(jordanRow, findsNothing);

      await tapButton(tester, strings.birthdayHomeSayHappy, settle: false);
      expect(
        routerPath(tester),
        AppRoutes.crewChatOn(AppRoutes.home, world.groupId),
      );
    });

    testWidgets('before Jordan opens it, only the first sentence', (
      tester,
    ) async {
      final world = friendsWorld(today: jordanBirthday);
      final sent = FakeTimeZone.central.momentAt(jordanBirthday);
      final opened = jordanPlan(world.groupId, signedCount: 3, sentAt: sent);
      putPlan(world, opened, home: FriendToday(opened));
      await pumpFriends(tester, world);
      expect(find.text('The card went out with 3 messages.'), findsOneWidget);
    });

    testWidgets('with no card, no line', (tester) async {
      final world = friendsWorld(today: jordanBirthday);
      final none = jordanPlan(world.groupId, signedCount: 0);
      putPlan(world, none, home: FriendToday(none));
      await pumpFriends(tester, world);
      final card = find.byType(HomeFriendTodayCard);
      expect(card, findsOneWidget);
      expect(
        find.descendant(of: card, matching: find.textContaining('card went')),
        findsNothing,
      );
    });

    testWidgets('Open the birthday plan reads the day and what was sent', (
      tester,
    ) async {
      final world = friendsWorld(today: jordanBirthday);
      final sent = FakeTimeZone.central.momentAt(jordanBirthday);
      final plan = jordanPlan(world.groupId, signedCount: 3, sentAt: sent);
      putPlan(world, plan, home: FriendToday(plan));
      await pumpFriends(tester, world);

      await tapButton(tester, strings.birthdayOpenPlan);
      expect(onPlan(find.text('Tuesday, Dec 15 · today')), findsOneWidget);
      expect(
        onPlan(
          find.text(
            'The card went out on the day. This plan stays open from '
            'Jordan’s profile until Dec 22.',
          ),
        ),
        findsOneWidget,
      );
      expect(onPlan(find.text('Sent with 3 messages')), findsOneWidget);
    });
  });

  group('the Crew tab (V2BdayCrew, Done when 3)', () {
    testWidgets('a friend’s tile with an open plan gains the gift and '
        '“Sign the card”, and opens the plan', (tester) async {
      final world = friendsWorld();
      putPlan(world, jordanPlan(world.groupId));
      await pumpFriends(tester, world);
      await openCrew(tester);

      final tile = onCrew(
        find.ancestor(
          of: find.text('Jordan'),
          matching: find.byType(CrewBirthdayCard),
        ),
      );
      expect(tester.widget<CrewBirthdayCard>(tile).plan?.id, jordanPlanId);
      expect(
        find.descendant(
          of: tile,
          matching: find.text(strings.birthdaySignCard),
        ),
        findsOneWidget,
      );
      expect(
        tester
            .widgetList<AppIcon>(
              find.descendant(of: tile, matching: find.byType(AppIcon)),
            )
            .map((icon) => icon.icon),
        contains(AppIcons.gift),
      );
      expect(
        find.bySemanticsLabel(
          'Jordan’s birthday, Dec 15, in 14 days. Birthday plan open. '
          'You haven’t signed the card.',
        ),
        findsOneWidget,
      );
      // Other tiles are as they were.
      for (final other in tester.widgetList<CrewBirthdayCard>(
        onCrew(find.byType(CrewBirthdayCard)),
      )) {
        if (other.birthday.member.id != jordan.id) expect(other.plan, isNull);
      }

      await tester.tap(tile);
      await tester.pumpAndSettle();
      expect(
        routerPath(tester),
        AppRoutes.birthdayPlan(AppRoutes.crew, jordanPlanId),
      );
      expect(planBack(strings.tabCrew), findsOneWidget);
    });

    testWidgets('once you have signed, the tile counts down again with the '
        'gift kept (Decided 8)', (tester) async {
      final world = friendsWorld();
      putPlan(world, jordanPlan(world.groupId, youSigned: true));
      await pumpFriends(tester, world);
      await openCrew(tester);

      final tile = onCrew(
        find.ancestor(
          of: find.text('Jordan'),
          matching: find.byType(CrewBirthdayCard),
        ),
      );
      expect(
        find.descendant(
          of: tile,
          matching: find.text(strings.birthdaySignCard),
        ),
        findsNothing,
      );
      expect(
        find.bySemanticsLabel(
          'Jordan’s birthday, Dec 15, in 14 days. Birthday plan open.',
        ),
        findsOneWidget,
      );
    });

    testWidgets('the day after, the tile is back to how it was and opens '
        'the profile', (tester) async {
      final world = friendsWorld(today: const CalendarDay(2026, 12, 16));
      putPlan(
        world,
        jordanPlan(
          world.groupId,
          sentAt: FakeTimeZone.central.momentAt(jordanBirthday),
        ),
      );
      await pumpFriends(tester, world);
      await openCrew(tester);
      for (final tile in tester.widgetList<CrewBirthdayCard>(
        onCrew(find.byType(CrewBirthdayCard)),
      )) {
        expect(tile.plan, isNull);
      }
    });
  });

  group('a friend’s profile (V2BdayMember, Done when 3 and 12)', () {
    testWidgets('Open the birthday plan, and who can’t see it; the plan’s '
        'back names them', (tester) async {
      final world = friendsWorld();
      putPlan(world, jordanPlan(world.groupId));
      await pumpFriends(tester, world);
      await openCrew(tester);
      await openJordan(tester);

      Finder onMember(Finder finder) =>
          find.descendant(of: find.byType(MemberScreen), matching: finder);
      expect(onMember(find.text('Jordan can’t see the plan.')), findsOneWidget);
      await tapButton(tester, strings.birthdayOpenPlan);
      expect(
        routerPath(tester),
        AppRoutes.birthdayPlan(AppRoutes.crewMember(jordan.id), jordanPlanId),
      );
      expect(planBack('Jordan'), findsOneWidget);

      await tester.tap(planBack('Jordan'));
      await tester.pumpAndSettle();
      expect(routerPath(tester), AppRoutes.crewMember(jordan.id));
    });

    testWidgets('after the day the plan opens from their profile for the 7 '
        'days, as V2BdayPlanAfter (Done when 12)', (tester) async {
      final world = friendsWorld(today: const CalendarDay(2026, 12, 17));
      final sent = FakeTimeZone.central.momentAt(jordanBirthday);
      putPlan(
        world,
        jordanPlan(
          world.groupId,
          signedCount: 3,
          sentAt: sent,
          openedAt: sent.add(const Duration(hours: 9)),
        ),
      );
      await pumpFriends(tester, world);
      await openCrew(tester);
      await openJordan(tester);
      await tapButton(tester, strings.birthdayOpenPlan);

      expect(onPlan(find.text('Tuesday, Dec 15 · 2 days ago')), findsOneWidget);
      expect(
        onPlan(
          find.text(
            'The card went out on the day. This plan stays open from '
            'Jordan’s profile until Dec 22.',
          ),
        ),
        findsOneWidget,
      );
      expect(
        onPlan(find.text('Sent with 3 messages · Jordan opened it')),
        findsOneWidget,
      );
    });

    testWidgets('once the plan closes, the profile has no button', (
      tester,
    ) async {
      final world = friendsWorld(today: const CalendarDay(2026, 12, 22));
      putPlan(
        world,
        jordanPlan(
          world.groupId,
          sentAt: FakeTimeZone.central.momentAt(jordanBirthday),
        ),
      );
      await pumpFriends(tester, world);
      await openCrew(tester);
      await openJordan(tester);
      expect(find.text(strings.birthdayOpenPlan), findsNothing);
    });
  });

  testWidgets('a plan you can’t read gets the way back', (tester) async {
    final world = friendsWorld();
    await pumpFriends(tester, world);
    await tester.tap(tabBarLabel(strings.tabHome));
    await tester.pumpAndSettle();
    unawaited(
      GoRouter.of(
        tester.element(find.byType(AppTabBar)),
      ).push<void>(AppRoutes.birthdayPlan(AppRoutes.home, 'gone')),
    );
    await tester.pumpAndSettle();
    expect(onPlan(find.text(strings.birthdayPlanGoneTitle)), findsOneWidget);
    expect(onPlan(find.text('Back to Home')), findsOneWidget);
  });
}
