// "Each phone registers for pushes along with its time zone": when the
// phone registers its token, and when it doesn't, through the app's one
// DeviceRegistration, on fakes for the push service, the permission and
// the server.
import 'dart:async';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:rounds/core/clock/time_zone_provider.dart';
import 'package:rounds/core/pushes/device_failure.dart';
import 'package:rounds/core/pushes/device_registration.dart';
import 'package:rounds/core/pushes/push_messages.dart';
import 'package:rounds/core/pushes/push_permission.dart';
import 'package:rounds/core/pushes/push_providers.dart';
import 'package:rounds/core/setup/setup_gate.dart';
import 'package:rounds/core/setup/setup_stage.dart';
import 'package:rounds/core/theme/timing.dart';

import '../../support/fake_pushes.dart';
import '../../support/fake_time_zone.dart';

/// Where setup stands, as the test moves it.
class _Stage extends Notifier<SetupStage> {
  @override
  SetupStage build() => SetupStage.checking;

  void moveTo(SetupStage stage) => state = stage;
}

final _stage = NotifierProvider<_Stage, SetupStage>(_Stage.new);

typedef World = ({
  ProviderContainer container,
  FakePushMessages messages,
  FakePushPermission permission,
  FakeDeviceRepository devices,
  FakeZoneName zone,
});

World world({
  PushMessages? messages,
  PushPermissionState permission = PushPermissionState.allowed,
}) {
  final fakeMessages = FakePushMessages();
  final fakePermission = FakePushPermission(state: permission);
  final devices = FakeDeviceRepository();
  final zone = FakeZoneName('America/New_York');
  final container = ProviderContainer(
    overrides: [
      setupStageProvider.overrideWith((ref) => ref.watch(_stage)),
      pushMessagesProvider.overrideWithValue(messages ?? fakeMessages),
      pushPermissionProvider.overrideWithValue(fakePermission),
      deviceRepositoryProvider.overrideWithValue(devices),
      phoneZoneNameProvider.overrideWithValue(zone),
    ],
  );
  addTearDown(container.dispose);
  return (
    container: container,
    messages: fakeMessages,
    permission: fakePermission,
    devices: devices,
    zone: zone,
  );
}

/// Starts the registration, as the app root does by watching it, and moves
/// setup to [stage].
Future<DeviceRegistration> start(World w, {SetupStage? stage}) async {
  final registration = w.container
      .listen(deviceRegistrationProvider, (_, _) {})
      .read();
  if (stage != null) w.container.read(_stage.notifier).moveTo(stage);
  await pumpEventQueue();
  return registration;
}

void main() {
  test('once set up with pushes allowed, it registers the token, the '
      'platform and the zone the phone is in', () async {
    final w = world();
    await start(w, stage: SetupStage.ready);

    expect(w.devices.registers, [
      (
        action: 'register',
        token: 'token-1',
        platform: PushPlatform.ios,
        timeZone: 'America/New_York',
      ),
    ]);
  });

  test('nothing before the person is set up', () async {
    final w = world();
    await start(w);
    for (final stage in [
      SetupStage.signedOut,
      SetupStage.checking,
      SetupStage.failed,
      SetupStage.needsProfile,
      SetupStage.needsGroup,
    ]) {
      w.container.read(_stage.notifier).moveTo(stage);
      await pumpEventQueue();
    }
    expect(w.devices.calls, isEmpty);

    w.container.read(_stage.notifier).moveTo(SetupStage.ready);
    await pumpEventQueue();
    expect(w.devices.registers, hasLength(1));
  });

  test('nothing while pushes are askable or blocked', () async {
    for (final state in [
      PushPermissionState.askable,
      PushPermissionState.blocked,
    ]) {
      final w = world(permission: state);
      final registration = await start(w, stage: SetupStage.ready);
      await registration.resumed();
      expect(w.devices.calls, isEmpty, reason: state.name);
    }
  });

  test('nothing at all with no push service (NoPushMessages)', () async {
    final w = world(
      messages: const NoPushMessages(platform: PushPlatform.android),
    );
    final registration = await start(w, stage: SetupStage.ready);
    await registration.resumed();
    await registration.forget();
    expect(w.devices.calls, isEmpty);
  });

  test('again each time the app comes back, in the zone the phone is in '
      'now', () async {
    final w = world();
    final registration = await start(w, stage: SetupStage.ready);
    w.zone.name = 'America/Los_Angeles';
    await registration.resumed();

    expect(w.devices.registers.map((call) => call.timeZone), [
      'America/New_York',
      'America/Los_Angeles',
    ]);
  });

  test(
    'a resume with pushes turned on in Settings since registers then',
    () async {
      final w = world(permission: PushPermissionState.blocked);
      final registration = await start(w, stage: SetupStage.ready);
      expect(w.devices.calls, isEmpty);

      w.permission.state = PushPermissionState.allowed;
      await registration.resumed();
      expect(w.devices.registers, hasLength(1));
    },
  );

  test('a resume before setup is done sends nothing', () async {
    final w = world();
    final registration = await start(w, stage: SetupStage.needsGroup);
    await registration.resumed();
    expect(w.devices.calls, isEmpty);
  });

  test('a new token from the push service is registered at once', () async {
    final w = world();
    await start(w, stage: SetupStage.ready);
    w.messages.newToken('token-2');
    await pumpEventQueue();

    expect(w.devices.registers.map((call) => call.token), [
      'token-1',
      'token-2',
    ]);
  });

  test('a new token before setup is done waits for it', () async {
    final w = world();
    await start(w, stage: SetupStage.needsProfile);
    w.messages.newToken('token-2');
    await pumpEventQueue();
    expect(w.devices.calls, isEmpty);

    w.container.read(_stage.notifier).moveTo(SetupStage.ready);
    await pumpEventQueue();
    expect(w.devices.registers.single.token, 'token-2');
  });

  test('a phone that can\'t name its zone registers in UTC, as the server '
      'does an event with none', () async {
    final w = world();
    w.zone.name = null;
    await start(w, stage: SetupStage.ready);
    expect(
      w.devices.registers.single.timeZone,
      DeviceRegistration.fallbackZone,
    );
    expect(DeviceRegistration.fallbackZone, 'UTC');
  });

  test('no token yet (iPhone before APNs answers) sends nothing', () async {
    final w = world();
    w.messages.currentToken = null;
    await start(w, stage: SetupStage.ready);
    expect(w.devices.calls, isEmpty);
  });

  test(
    'a register that fails is let go, and the next open tries again',
    () async {
      final w = world();
      w.devices.failWith = const DeviceFailure(DeviceProblem.unreachable);
      final registration = await start(w, stage: SetupStage.ready);
      w.devices.failWith = null;
      await registration.resumed();
      expect(w.devices.registers, hasLength(2));
    },
  );

  group('forget, before sign-out', () {
    test("takes this phone's token off the person", () async {
      final w = world();
      final registration = await start(w, stage: SetupStage.ready);
      await registration.forget();
      expect(w.devices.forgets.single.token, 'token-1');
    });

    test('never fails, whatever the server says', () async {
      final w = world();
      final registration = await start(w, stage: SetupStage.ready);
      w.devices.failWith = const DeviceFailure(DeviceProblem.signedOut);
      await expectLater(registration.forget(), completes);
      w.devices.failWith = StateError('anything at all');
      await expectLater(registration.forget(), completes);
    });

    // In a widget test, whose clock the test moves.
    testWidgets('gives up on a server that never answers, after the loading '
        'wait, so signing out is never held up for good', (tester) async {
      final w = world();
      w.devices.holdForget = Completer<void>();
      final registration = w.container.read(deviceRegistrationProvider);
      var done = false;
      unawaited(registration.forget().then((_) => done = true));

      await tester.pump(LoadingTiming.giveUpAfter - const Duration(seconds: 1));
      expect(done, isFalse);
      await tester.pump(const Duration(seconds: 1));
      expect(done, isTrue);
      expect(w.devices.forgets, hasLength(1));
    });
  });
}
