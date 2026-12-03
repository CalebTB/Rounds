// Pushes in the whole app, on fakes: the phone registers once its person
// is set up and again when the app comes back to the front; a push that
// lands while the app is open drops the in-app banner in, and tapping it
// opens what it is about ("In-app only", Motion 9); and signing out takes
// this phone's token off the person first, never held up by it.
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:rounds/core/navigation/app_routes.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:rounds/core/pushes/device_failure.dart';
import 'package:rounds/core/pushes/push_kind.dart';
import 'package:rounds/core/pushes/push_permission.dart';
import 'package:rounds/core/pushes/push_target.dart';
import 'package:rounds/core/theme/theme.dart';
import 'package:rounds/core/widgets/widgets.dart';
import 'package:rounds/features/event/event_screen.dart';

import '../../features/event/event_test_kit.dart';
import '../../features/settings/settings_test_kit.dart';
import '../../support/app_harness.dart';
import '../../support/fake_pushes.dart';
import '../../support/router_path.dart';

/// Taylor on Home with pushes allowed, Friendsgiving in her group, and a
/// push service and the server's tokens to watch.
Future<
  ({
    EventWorld world,
    String id,
    FakePushMessages pushes,
    FakeDeviceRepository devices,
  })
>
open(WidgetTester tester) async {
  final world = EventWorld(taylor);
  final id = world.friendsgiving();
  final pushes = FakePushMessages();
  final devices = FakeDeviceRepository();
  await pumpApp(
    tester,
    auth: world.auth,
    crew: world.crew,
    events: world.events,
    clock: world.clock,
    timeZone: zone,
    pushMessages: pushes,
    devices: devices,
    pushPermission: FakePushPermission(state: PushPermissionState.allowed),
  );
  return (world: world, id: id, pushes: pushes, devices: devices);
}

/// The push reaches the banner and the banner's drop runs its course: a
/// frame to hear it, one to start the drop, then the drop.
Future<void> landed(WidgetTester tester) async {
  await tester.pump();
  await tester.pump();
  await tester.pump(AppDurations.durationBase + AppDurations.durationPress);
}

/// Signs out the way a person does: Settings' Sign out, then its sheet's
/// (Sprint 11; the top bar's development sheet is gone).
Future<void> signOut(WidgetTester tester) async {
  await openSettings(tester);
  await tapAndSettle(tester, actionRow(strings.settingsSignOut));
  await tapAndSettle(tester, sheetButton(strings.settingsSignOutConfirm));
}

void main() {
  // Sign out forgets the pay links ask, kept in the phone's preferences.
  setUp(() => SharedPreferences.setMockInitialValues({}));

  tearDown(() {
    // Leave the binding in front for the next test.
    TestWidgetsFlutterBinding.instance.handleAppLifecycleStateChanged(
      AppLifecycleState.resumed,
    );
  });

  testWidgets('a set-up person with pushes allowed is registered with the '
      "phone's zone as the app opens", (tester) async {
    final app = await open(tester);
    expect(app.devices.registers.single.token, 'token-1');
    expect(app.devices.registers.single.timeZone, 'America/Chicago');
  });

  testWidgets('coming back to the front registers again', (tester) async {
    final app = await open(tester);
    for (final state in [
      AppLifecycleState.inactive,
      AppLifecycleState.hidden,
      AppLifecycleState.paused,
      AppLifecycleState.hidden,
      AppLifecycleState.inactive,
      AppLifecycleState.resumed,
    ]) {
      tester.binding.handleAppLifecycleStateChanged(state);
      await tester.pump();
    }
    await tester.pumpAndSettle();
    expect(app.devices.registers, hasLength(2));
  });

  testWidgets('a push while the app is open drops the banner in over the '
      'tabs; tapping it opens the event inside Home', (tester) async {
    final app = await open(tester);

    app.pushes.arrive(
      PushArrival(
        target: PushTarget(kind: PushKind.reminder, eventId: app.id),
        title: 'Friendsgiving is tomorrow',
        body: 'Sat at 5 PM',
      ),
    );
    await landed(tester);
    expect(find.byType(AppPushBanner), findsOneWidget);
    expect(find.text('Friendsgiving is tomorrow'), findsOneWidget);
    expect(tester.getRect(find.byType(AppPushBanner)).top, greaterThan(0));
    expect(find.byType(AppTabBar), findsOneWidget);

    await tester.tap(find.byType(AppPushBanner));
    await tester.pumpAndSettle();
    expect(routerPath(tester), AppRoutes.eventOn(AppRoutes.home, app.id));
    expect(find.byType(EventScreen), findsOneWidget);
    expect(find.byType(AppPushBanner), findsNothing);
  });

  testWidgets('the same push twice shows twice', (tester) async {
    final app = await open(tester);
    final arrival = PushArrival(
      target: PushTarget(kind: PushKind.rsvpNudge, eventId: app.id),
      title: 'Jordan nudged you',
    );
    for (var i = 0; i < 2; i++) {
      app.pushes.arrive(arrival);
      await landed(tester);
      expect(find.byType(AppPushBanner), findsOneWidget, reason: 'push $i');
      await tester.pumpAndSettle();
      expect(find.byType(AppPushBanner), findsNothing);
    }
  });

  testWidgets("signing out first takes this phone's token off the person", (
    tester,
  ) async {
    final app = await open(tester);
    var signOutsAtForget = -1;
    app.devices.onForget = () => signOutsAtForget = app.world.auth.signOuts;

    await signOut(tester);

    expect(app.devices.forgets.single.token, 'token-1');
    expect(signOutsAtForget, 0, reason: 'forgotten before signing out');
    expect(app.world.auth.signOuts, 1);
  });

  testWidgets('a forget that fails never stops the sign-out', (tester) async {
    final app = await open(tester);
    app.devices.failWith = const DeviceFailure(DeviceProblem.unreachable);

    await signOut(tester);

    expect(app.devices.forgets, hasLength(1));
    expect(app.world.auth.signOuts, 1);
  });
}
