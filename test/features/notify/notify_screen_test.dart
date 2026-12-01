// Allow notifications (MvpNotify): "shows once at the end of setup, and
// once to friends who joined before this sprint"; "'Not now' must not
// trigger the system prompt, so the app can ask again later" (set 1's
// build notes). Through the real router on fakes.
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';
import 'package:rounds/core/auth/stand_in/test_people.dart';
import 'package:rounds/core/navigation/app_routes.dart';
import 'package:rounds/core/navigation/tab_bar_arrival.dart';
import 'package:rounds/core/pushes/push_permission.dart';
import 'package:rounds/core/setup/first_arrival.dart';
import 'package:rounds/core/setup/setup_gate.dart';
import 'package:rounds/core/theme/theme.dart';
import 'package:rounds/core/widgets/widgets.dart';
import 'package:rounds/features/crew/crew_providers.dart';
import 'package:rounds/features/home/home_screen.dart';
import 'package:rounds/features/join/join_or_start_screen.dart';
import 'package:rounds/features/notify/notify_screen.dart';

import '../../support/app_harness.dart';
import '../../support/fake_auth.dart';
import '../../support/fake_crew_repository.dart';
import '../../support/fake_profile_repository.dart';
import '../../support/fake_pushes.dart';
import '../../support/router_path.dart';

final sam = testPeople[0];
final taylor = testPeople[6];

Finder get turnOn => find.text(strings.notifyTurnOn);
Finder get notNow => find.text(strings.notifyNotNow);

/// A phone with its own permission, its record of the ask, a push service
/// and the server's device tokens, all fakes.
class PushPhone {
  PushPhone({
    PushPermissionState permission = PushPermissionState.askable,
    PushPermissionState answer = PushPermissionState.allowed,
    bool asked = false,
  }) : permission = FakePushPermission(state: permission, afterRequest: answer),
       ask = FakeNotifyAskStore(wasAsked: asked);

  final FakePushPermission permission;
  final FakeNotifyAskStore ask;
  final pushes = FakePushMessages();
  final devices = FakeDeviceRepository();
}

/// Sam, set up before Sprint 6, opening the app on [phone].
Future<void> openAsSam(WidgetTester tester, PushPhone phone) => pumpApp(
  tester,
  auth: FakeAuth.signedInAs(sam),
  pushPermission: phone.permission,
  notifyAsk: phone.ask,
  pushMessages: phone.pushes,
  devices: phone.devices,
);

void main() {
  group('someone set up before Sprint 6, at their next open', () {
    testWidgets('sees it once: the board\'s heading, line, four rows and '
        'two buttons, with no tab bar and no way back', (tester) async {
      final phone = PushPhone();
      await openAsSam(tester, phone);

      expect(routerPath(tester), AppRoutes.notify);
      expect(find.byType(NotifyScreen), findsOneWidget);
      expect(find.byType(AppTabBar), findsNothing);
      expect(find.byType(AppTopBar), findsNothing);
      for (final words in [
        strings.notifyTitle,
        strings.notifyNote('Rounds'),
        strings.notifyRemindersTitle,
        strings.notifyRemindersNote,
        strings.notifyAnswersTitle,
        strings.notifyAnswersNote,
        strings.notifyBirthdaysTitle,
        strings.notifyBirthdaysNote,
        strings.notifyPaybacksTitle,
        strings.notifyPaybacksNote,
        strings.notifyTurnOn,
        strings.notifyNotNow,
      ]) {
        expect(find.text(words), findsOneWidget, reason: words);
      }
      final icons = tester
          .widgetList<AppRowIcon>(find.byType(AppRowIcon))
          .map((tile) => tile.icon);
      expect(icons, [
        AppIcons.calendar,
        AppIcons.checkLight,
        AppIcons.gift,
        AppIcons.money,
      ]);
    });

    testWidgets('Turn on notifications shows the phone\'s prompt, keeps the '
        'answer, registers this phone and opens Home', (tester) async {
      final phone = PushPhone();
      await openAsSam(tester, phone);

      await tester.tap(turnOn);
      await tester.pumpAndSettle();

      expect(phone.permission.requests, 1);
      expect(phone.ask.marks, 1);
      expect(phone.devices.registers.single.token, 'token-1');
      expect(routerPath(tester), AppRoutes.home);
      expect(find.byType(HomeScreen), findsOneWidget);
      expect(find.byType(NotifyScreen), findsNothing);
    });

    testWidgets('Turn on and then Don\'t Allow still opens Home, with nothing '
        'registered', (tester) async {
      final phone = PushPhone(answer: PushPermissionState.blocked);
      await openAsSam(tester, phone);

      await tester.tap(turnOn);
      await tester.pumpAndSettle();

      expect(phone.permission.requests, 1);
      expect(phone.ask.marks, 1);
      expect(phone.devices.registers, isEmpty);
      expect(routerPath(tester), AppRoutes.home);
    });

    testWidgets('Not now never shows the phone\'s prompt: it keeps the '
        'answer and opens Home', (tester) async {
      final phone = PushPhone();
      await openAsSam(tester, phone);

      await tester.tap(notNow);
      await tester.pumpAndSettle();

      expect(phone.permission.requests, 0);
      expect(phone.permission.state, PushPermissionState.askable);
      expect(phone.ask.marks, 1);
      expect(phone.devices.calls, isEmpty);
      expect(routerPath(tester), AppRoutes.home);
    });

    testWidgets('a second tap while the first answer is on its way does '
        'nothing', (tester) async {
      final phone = PushPhone();
      await openAsSam(tester, phone);

      await tester.tap(notNow);
      await tester.tap(turnOn, warnIfMissed: false);
      await tester.pumpAndSettle();

      expect(phone.permission.requests, 0);
      expect(phone.ask.marks, 1);
    });

    testWidgets('once answered it never shows again', (tester) async {
      final phone = PushPhone(asked: true);
      await openAsSam(tester, phone);

      expect(routerPath(tester), AppRoutes.home);
      expect(phone.ask.marks, 0);
    });
  });

  group('with nothing to ask, it doesn\'t show and isn\'t marked asked', () {
    for (final state in [
      PushPermissionState.allowed,
      PushPermissionState.blocked,
    ]) {
      testWidgets('pushes already ${state.name}', (tester) async {
        final phone = PushPhone(permission: state);
        await openAsSam(tester, phone);

        expect(routerPath(tester), AppRoutes.home);
        expect(find.byType(NotifyScreen), findsNothing);
        expect(phone.ask.marks, 0);
        expect(phone.permission.requests, 0);
      });
    }
  });

  testWidgets('nobody reaches it by its path once it is answered', (
    tester,
  ) async {
    final phone = PushPhone(asked: true);
    await openAsSam(tester, phone);
    GoRouter.of(
      tester.element(find.byType(Navigator).first),
    ).go(AppRoutes.notify);
    await tester.pumpAndSettle();
    expect(routerPath(tester), AppRoutes.home);
  });

  group('at the end of setup', () {
    ({FakeAuth auth, FakeProfileRepository profiles, FakeCrewRepository crew})
    brandNewTaylor() {
      final auth = FakeAuth.signedInAs(taylor);
      final profiles = FakeProfileRepository(withProfile: [sam.id, taylor.id]);
      final crew = FakeCrewRepository(
        caller: () => auth.current?.id,
        profiles: profiles,
      );
      crew.addGroup(name: 'The Usuals', members: [sam.id]);
      return (auth: auth, profiles: profiles, crew: crew);
    }

    testWidgets('it follows Join or start a group, and the first Home after '
        'it still plays its arrival (Motion 23)', (tester) async {
      final world = brandNewTaylor();
      final phone = PushPhone();
      await pumpApp(
        tester,
        auth: world.auth,
        profiles: world.profiles,
        crew: world.crew,
        pushPermission: phone.permission,
        notifyAsk: phone.ask,
      );
      expect(find.byType(JoinOrStartScreen), findsOneWidget);

      final container = ProviderScope.containerOf(
        tester.element(find.byType(Navigator).first),
      );
      final id = await container
          .read(crewRepositoryProvider)
          .startGroup('The Usuals');
      container.read(setupGateProvider.notifier).groupEntered(id);
      await tester.pumpAndSettle();

      expect(routerPath(tester), AppRoutes.notify);
      expect(find.byType(NotifyScreen), findsOneWidget);
      expect(container.read(firstArrivalProvider).pending, isTrue);

      await tester.tap(notNow);
      await tester.pump();
      await tester.pump(AppDurations.durationFast ~/ 2);

      final arrival = tester.widget<TabBarArrival>(find.byType(TabBarArrival));
      expect(arrival.arriving, isTrue);
      expect(container.read(firstArrivalProvider).pending, isFalse);
      final blocks = tester.widgetList<RiseIn>(
        find.descendant(
          of: find.byType(HomeScreen),
          matching: find.byType(RiseIn),
        ),
      );
      expect(blocks, isNotEmpty);
      expect(blocks.map((block) => block.play), everyElement(isTrue));
      await tester.pump(
        AppDurations.durationFast +
            AppDurations.durationStagger * 3 +
            AppDurations.durationBase * 2,
      );
      expect(find.text(strings.homeNewYoureIn('The Usuals')), findsOneWidget);
      await tester.pumpAndSettle();
    });
  });
}
