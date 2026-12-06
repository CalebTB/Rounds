// Sprint 15, Release: its "Done when" list, line by line. What only a real
// phone can show is in docs/sprints/sprint-15-phone-steps.md.
//
//   1. find Rounds in the stores and install it -> phone only (step 1);
//      Android is on hold, so Google Play waits
//   2. an old build shows Update required       -> group 2
//   3. a first open offline; Home offline       -> group 3
//   4. a stranger makes an account, starts a
//      group and deletes the account            -> group 4 (the server side
//      of a sole owner's delete is in supabase/tests/)
import 'package:flutter/foundation.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:rounds/core/auth/account_button.dart';
import 'package:rounds/core/auth/stand_in/test_people.dart';
import 'package:rounds/core/config/app_config.dart';
import 'package:rounds/core/launch/app_version.dart';
import 'package:rounds/core/links/store_links.dart';
import 'package:rounds/core/navigation/app_routes.dart';
import 'package:rounds/features/crew/crew_failure.dart';
import 'package:rounds/features/home/home_screen.dart';
import 'package:rounds/features/money/money_failure.dart';
import 'package:rounds/features/sign_in/welcome_screen.dart';
import 'package:rounds/features/system/no_connection_screen.dart';
import 'package:rounds/features/system/update_required_screen.dart';
import 'package:rounds/features/you/you_screen.dart';

import '../core/setup/brand_new_walk_test.dart'
    show fillInYourProfile, skipPayLinks, tapShown, typeShown;
import '../features/home/home_offline_test.dart' show samsPlans;
import '../features/home/home_support.dart' show groupOf, onHome, sam;
import '../features/join/join_or_start_test_world.dart' as join;
import '../features/settings/settings_test_kit.dart'
    show actionRow, sheetButton, tapAndSettle;
import '../features/sign_in/sign_in_test_world.dart'
    show SignInWorld, button, codeField, emailField, typeCode;
import '../support/app_harness.dart';
import '../support/fake_auth.dart';
import '../support/fake_launch_versions.dart';
import '../support/fake_link_opener.dart';
import '../support/fake_money_repository.dart';
import '../support/fake_online_status.dart';
import '../support/fake_saved_plans_store.dart';
import '../support/fake_settings.dart';
import '../support/router_path.dart';

void main() {
  group('2. a build older than the oldest supported shows Update required, '
      'which cannot be closed', () {
    for (final signedIn in [false, true]) {
      testWidgets('signed ${signedIn ? 'in' : 'out'}: shown, stays on a '
          'system back, and Update asks for the store', (tester) async {
        final links = FakeLinkOpener();
        await pumpApp(
          tester,
          auth: signedIn
              ? FakeAuth.signedInAs(testPeople[0])
              : FakeAuth.signedOut(),
          links: links,
          overrides: launchOverrides(
            installed: FakeInstalledVersion(const AppVersion(1, 0, 0)),
            minimum: FakeMinimumVersions(const AppVersion(1, 1, 0)),
          ),
        );
        expect(find.byType(UpdateRequiredScreen), findsOneWidget);
        expect(routerPath(tester), AppRoutes.updateRequired);
        expect(find.byType(HomeScreen), findsNothing);
        expect(find.byType(WelcomeScreen), findsNothing);

        // A system back (Android's back, the edge swipe) leaves it showing.
        await tester.binding.handlePopRoute();
        await tester.pumpAndSettle();
        expect(find.byType(UpdateRequiredScreen), findsOneWidget);
        expect(routerPath(tester), AppRoutes.updateRequired);

        await tester.tap(
          find.text(strings.updateRequiredButton(AppConfig.appName)),
        );
        await tester.pumpAndSettle();
        expect(links.opened, [storePage(defaultTargetPlatform)]);
        expect(find.byType(UpdateRequiredScreen), findsOneWidget);
      });
    }
  });

  group('3. no connection', () {
    testWidgets('a first open offline, nothing saved, shows No connection; '
        'Try again, back online, goes on to Welcome', (tester) async {
      final online = FakeOnlineStatus(online: false);
      await pumpApp(
        tester,
        auth: FakeAuth.signedOut(),
        online: online,
        overrides: launchOverrides(onlineAtStart: false),
      );
      expect(find.byType(NoConnectionScreen), findsOneWidget);
      expect(find.byType(WelcomeScreen), findsNothing);

      // Still offline: Try again stays put.
      await tester.tap(find.text(strings.errorStateTryAgain));
      await tester.pumpAndSettle();
      expect(find.byType(NoConnectionScreen), findsOneWidget);

      online.online = true;
      await tester.tap(find.text(strings.errorStateTryAgain));
      await tester.pumpAndSettle();
      expect(find.byType(WelcomeScreen), findsOneWidget);
      expect(find.byType(NoConnectionScreen), findsNothing);
    });

    testWidgets('signed in, offline at start, plans saved, the look-up '
        'failing: Home with "You\'re offline" and the saved Up next', (
      tester,
    ) async {
      final auth = FakeAuth.signedInAs(sam);
      final world = groupOf(auth, [sam, testPeople[1]]);
      world.crew.groupError = const CrewFailure(CrewProblem.unreachable);
      final money = FakeMoneyRepository(me: () => auth.current?.id)
        ..failure = MoneyFailureKind.offline;
      final store = FakeSavedPlansStore()
        ..plans[sam.id] = samsPlans(world.groupId);
      await pumpApp(
        tester,
        auth: auth,
        crew: world.crew,
        money: money,
        savedPlans: store,
        online: FakeOnlineStatus(online: false),
        overrides: launchOverrides(onlineAtStart: false, savedPlans: true),
      );
      expect(find.byType(NoConnectionScreen), findsNothing);
      expect(find.byType(HomeScreen), findsOneWidget);
      expect(onHome(strings.offlineBannerTitle), findsOneWidget);
      expect(onHome('Friendsgiving'), findsOneWidget);
    });
  });

  group('4. a stranger makes an account, starts a group and deletes the '
      'account', () {
    testWidgets('email code, Your profile, Start a group, Settings, Delete '
        'account, back at Welcome', (tester) async {
      final taylor = testPeople[6];
      final world = SignInWorld(brandNew: true, person: taylor);
      final account = FakeAccountRepository(calls: []);
      await pumpApp(
        tester,
        auth: world.auth,
        emailSignIn: world.emailSignIn,
        captchaTokens: world.captcha,
        appleSignIn: world.apple,
        profiles: world.profiles,
        crew: world.crew,
        clock: world.clock,
        incomingLinks: world.links,
        account: account,
      );

      // Welcome, then the email and the code from the mail.
      expect(find.byType(WelcomeScreen), findsOneWidget);
      await tapShown(tester, find.text(strings.welcomeContinueWithEmail));
      await tester.enterText(emailField.first, taylor.email);
      await tester.pumpAndSettle();
      await tapShown(tester, button(strings.signInSendCode));
      expect(codeField, findsOneWidget);
      await typeCode(tester, world.emailSignIn.rightCode);
      for (var i = 0; i < 20; i++) {
        await tester.pump(const Duration(milliseconds: 100));
      }
      await tester.pumpAndSettle();

      // Setup: Your profile, Pay links skipped, a group of her own.
      await fillInYourProfile(tester);
      await skipPayLinks(tester);
      await typeShown(tester, join.groupNameField, 'The Usuals');
      await tapShown(tester, join.mainButton);
      await tester.pumpAndSettle();
      expect(find.byType(HomeScreen), findsOneWidget);
      expect(world.crew.groupOf(taylor.id), isNotNull);

      // Home, your initial, Your profile, Settings, Delete account.
      await tester.tap(
        find.descendant(
          of: find.byType(HomeScreen),
          matching: find.byType(AccountButton),
        ),
      );
      await tester.pumpAndSettle();
      expect(find.byType(YouScreen), findsOneWidget);
      await tapAndSettle(
        tester,
        find.descendant(
          of: find.byType(YouScreen),
          matching: find.text(strings.youSettings),
        ),
      );
      await tapAndSettle(tester, actionRow(strings.settingsDeleteAccount));
      expect(find.text(strings.settingsDeleteTitle), findsOneWidget);
      await tapAndSettle(tester, sheetButton(strings.settingsDeleteConfirm));

      // The account went, and the phone signed out.
      // Clearing what the phone kept for her has a wait of its own.
      await tester.pump(const Duration(seconds: 30));
      await tester.pumpAndSettle();
      expect(account.deletes, 1);
      expect(world.auth.signOuts, 1);
      world.auth.emit(null); // what Supabase says once the sign-out lands
      await tester.pumpAndSettle();
      expect(find.byType(WelcomeScreen), findsOneWidget);
      expect(find.byType(HomeScreen), findsNothing);
      expect(tester.takeException(), isNull);
    });
  });
}
