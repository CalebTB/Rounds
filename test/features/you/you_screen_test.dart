// Your profile (MvpYou): your initial on every tab and your own row on Crew
// open it, inside the tab it was opened from; it shows your name, group,
// birthday, pay links, group card and Settings row. The group card opens
// Group settings over it, with back to it. A tab left on Your profile comes
// back on its root screen.
import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:rounds/core/auth/account_button.dart';
import 'package:rounds/core/navigation/app_routes.dart';
import 'package:rounds/core/widgets/top_bar/top_bar_back.dart';
import 'package:rounds/core/widgets/widgets.dart';
import 'package:rounds/features/crew/crew_member_row.dart';
import 'package:rounds/features/crew/crew_screen.dart';
import 'package:rounds/features/events/events_screen.dart';
import 'package:rounds/features/manage/manage_screen.dart';
import 'package:rounds/features/money_tab/money_screen.dart';
import 'package:rounds/features/settings/settings_screen.dart';
import 'package:rounds/features/money/pay_links.dart';
import 'package:rounds/features/you/edit_profile_screen.dart';
import 'package:rounds/features/you/you_repository.dart';
import 'package:rounds/features/you/you_screen.dart';

import '../../support/app_harness.dart';
import '../../support/router_path.dart';
import 'you_test_kit.dart';

String path(WidgetTester tester) => routerPath(tester);

void main() {
  testWidgets('your initial on Home opens Your profile inside Home, its '
      'back reading Home', (tester) async {
    await pumpYou(tester);
    await openYouFromHome(tester);

    expect(find.byType(YouScreen), findsOneWidget);
    expect(path(tester), AppRoutes.youOn(AppRoutes.home));
    expect(
      find.descendant(
        of: find.byType(TopBarBack),
        matching: find.text(strings.tabHome),
      ),
      findsOneWidget,
    );
    expect(find.byType(AppTabBar), findsOneWidget);

    await tester.tap(find.byType(TopBarBack));
    await tester.pumpAndSettle();
    expect(find.byType(YouScreen), findsNothing);
    expect(path(tester), AppRoutes.home);
  });

  for (final (tabRoot, label, screen) in [
    (AppRoutes.events, strings.tabEvents, EventsScreen),
    (AppRoutes.crew, strings.tabCrew, CrewScreen),
    (AppRoutes.money, strings.tabMoney, MoneyScreen),
  ]) {
    testWidgets('your initial on $label opens Your profile inside it', (
      tester,
    ) async {
      await pumpYou(tester);
      await tester.tap(tabBarLabel(label));
      await tester.pumpAndSettle();
      await tester.tap(
        find.descendant(
          of: find.byType(screen),
          matching: find.byType(AccountButton),
        ),
      );
      await tester.pumpAndSettle();

      expect(find.byType(YouScreen), findsOneWidget);
      expect(path(tester), AppRoutes.youOn(tabRoot));
      expect(
        find.descendant(
          of: find.byType(TopBarBack),
          matching: find.text(label),
        ),
        findsOneWidget,
      );
    });
  }

  testWidgets('the group card opens Group settings over Your profile, its '
      'back returning to Your profile', (tester) async {
    await pumpYou(tester);
    await openYouFromHome(tester);
    final card = onYou(find.text('7 members · Sam owns it'));
    await tester.ensureVisible(card);
    await tester.tap(card);
    await tester.pumpAndSettle();

    expect(find.byType(ManageScreen), findsOneWidget);
    expect(path(tester), AppRoutes.groupSettingsOn(AppRoutes.home));
    final back = find.descendant(
      of: find.byType(ManageScreen),
      matching: find.byType(TopBarBack),
    );
    expect(
      find.descendant(of: back, matching: find.text(strings.settingsBack)),
      findsOneWidget,
    );

    await tester.tap(back);
    await tester.pumpAndSettle();
    expect(find.byType(YouScreen), findsOneWidget);
    expect(path(tester), AppRoutes.youOn(AppRoutes.home));
  });

  testWidgets('a tab left on Your profile, or Settings over it, comes back '
      'on its root screen', (tester) async {
    await pumpYou(tester);
    await openYouFromHome(tester);
    final settings = onYou(find.text(strings.youSettings));
    await tester.ensureVisible(settings);
    await tester.pumpAndSettle();
    await tester.tap(settings);
    await tester.pumpAndSettle();
    expect(path(tester), AppRoutes.settingsOn(AppRoutes.home));

    await tester.tap(tabBarLabel(strings.tabCrew));
    await tester.pumpAndSettle();
    await tester.tap(tabBarLabel(strings.tabHome));
    // Gone at once: Settings and Your profile don't slide away as Home
    // crossfades in.
    await tester.pump();
    await tester.pump();
    expect(find.byType(SettingsScreen), findsNothing);
    expect(find.byType(YouScreen), findsNothing);
    await tester.pumpAndSettle();
    expect(path(tester), AppRoutes.home);

    // Once more: Your profile itself, then away and back.
    await openYouFromHome(tester);
    await tester.tap(tabBarLabel(strings.tabMoney));
    await tester.pumpAndSettle();
    await tester.tap(tabBarLabel(strings.tabHome));
    await tester.pumpAndSettle();
    expect(path(tester), AppRoutes.home);
  });

  testWidgets('your own row on Crew opens Your profile inside Crew', (
    tester,
  ) async {
    await pumpYou(tester);
    await tester.tap(tabBarLabel(strings.tabCrew));
    await tester.pumpAndSettle();
    final yours = find.descendant(
      of: find.byType(CrewScreen),
      matching: find.widgetWithText(CrewMemberRow, strings.crewYou),
    );
    // In the middle of the list, clear of the tab bar.
    await Scrollable.ensureVisible(tester.element(yours), alignment: 0.5);
    await tester.pumpAndSettle();
    await tester.tap(yours);
    await tester.pumpAndSettle();

    expect(find.byType(YouScreen), findsOneWidget);
    expect(path(tester), AppRoutes.youOn(AppRoutes.crew));
    expect(
      find.descendant(
        of: find.byType(TopBarBack),
        matching: find.text(strings.tabCrew),
      ),
      findsOneWidget,
    );
  });

  testWidgets('it shows your name, group, birthday, pay links, group and '
      'Settings', (tester) async {
    final world = await pumpYou(tester);
    world.money.putPayLinks(
      jordan.id,
      const PayLinks(venmo: 'jordan', cashApp: 'jordan'),
    );
    await openYouFromHome(tester);

    expect(onYou(find.text('Jordan')), findsOneWidget);
    expect(onYou(find.text('In The Usuals')), findsOneWidget);
    expect(onYou(find.text(strings.memberBirthdayLabel)), findsOneWidget);
    expect(onYou(find.text('@jordan')), findsOneWidget);
    expect(onYou(find.text(r'$jordan')), findsOneWidget);
    // Zelle isn't added: "Not added" and Add.
    expect(onYou(find.text(strings.youPayNotAdded)), findsOneWidget);
    expect(onYou(find.text(strings.youPayAdd)), findsOneWidget);
    expect(onYou(find.text('7 members · Sam owns it')), findsOneWidget);
    expect(onYou(find.text(strings.youSettings)), findsOneWidget);
    expect(onYou(find.text(strings.youSettingsDetail)), findsOneWidget);

    // Add opens Edit profile.
    await tester.tap(onYou(find.text(strings.youPayAdd)));
    await tester.pumpAndSettle();
    expect(find.byType(EditProfileScreen), findsOneWidget);
  });

  testWidgets('the owner reads "You own it"; Settings opens Settings in the '
      'same tab', (tester) async {
    await pumpYou(tester, person: sam);
    await openYouFromHome(tester);
    expect(onYou(find.text('7 members · You own it')), findsOneWidget);

    final settings = onYou(find.text(strings.youSettings));
    await tester.ensureVisible(settings);
    await tester.pumpAndSettle();
    await tester.tap(settings);
    await tester.pumpAndSettle();
    expect(path(tester), AppRoutes.settingsOn(AppRoutes.home));
  });

  testWidgets("a profile that can't be read shows the error state, and "
      'Retry reads it again', (tester) async {
    final world = await pumpYou(tester);
    world.you.failure = const YouFailure(YouProblem.unreachable);
    await openYouFromHome(tester);
    expect(onYou(find.text(strings.youLoadFailedTitle)), findsOneWidget);
    expect(editButton, findsNothing);

    world.you.failure = null;
    await tester.tap(onYou(find.text(strings.errorStateTryAgain)));
    await tester.pumpAndSettle();
    expect(onYou(find.text('Jordan')), findsOneWidget);
    expect(editButton, findsOneWidget);
  });
}
