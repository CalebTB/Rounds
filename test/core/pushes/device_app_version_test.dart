// "Pushes only to phones that can open them" (Chat piece 2, Builds 9): the
// phone sends its app version with its token, read through the installed
// version (`InstalledVersion`), so crew, headcount and poll pushes reach a
// phone on a version that has them. A version that can't be read is left
// out, and registering still goes on.
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:rounds/core/clock/time_zone_provider.dart';
import 'package:rounds/core/launch/app_version.dart';
import 'package:rounds/core/launch/version_providers.dart';
import 'package:rounds/core/pushes/device_registration.dart';
import 'package:rounds/core/pushes/push_permission.dart';
import 'package:rounds/core/pushes/push_providers.dart';
import 'package:rounds/core/setup/setup_gate.dart';
import 'package:rounds/core/setup/setup_stage.dart';

import '../../support/fake_launch_versions.dart';
import '../../support/fake_pushes.dart';
import '../../support/fake_time_zone.dart';

/// Registers once, set up with pushes allowed, with [installed] told as
/// `main.dart` tells it, or untold as in every other test. Returns what the
/// server was sent.
Future<FakeDeviceRepository> registerWith({
  FakeInstalledVersion? installed,
}) async {
  final devices = FakeDeviceRepository();
  final container = ProviderContainer(
    overrides: [
      setupStageProvider.overrideWithValue(SetupStage.ready),
      pushMessagesProvider.overrideWithValue(FakePushMessages()),
      pushPermissionProvider.overrideWithValue(
        FakePushPermission(state: PushPermissionState.allowed),
      ),
      deviceRepositoryProvider.overrideWithValue(devices),
      phoneZoneNameProvider.overrideWithValue(FakeZoneName('America/Chicago')),
      if (installed != null)
        installedVersionProvider.overrideWithValue(installed),
    ],
  );
  addTearDown(container.dispose);
  container.listen(deviceRegistrationProvider, (_, _) {});
  await pumpEventQueue();
  return devices;
}

void main() {
  test(
    'the token goes with this build\'s version, as major.minor.patch',
    () async {
      final devices = await registerWith(
        installed: FakeInstalledVersion(const AppVersion(1, 6, 0)),
      );
      expect(devices.registers, hasLength(1));
      expect(devices.appVersions, ['1.6.0']);
    },
  );

  test('a version that can\'t be read is left out, and the token still '
      'registers', () async {
    final failing = FakeInstalledVersion()..error = Exception('no plugin');
    final devices = await registerWith(installed: failing);
    expect(devices.registers, hasLength(1));
    expect(devices.appVersions, [null]);

    final unknown = await registerWith(installed: FakeInstalledVersion(null));
    expect(unknown.appVersions, [null]);
  });

  test('with no installed version told, as in tests, it registers without '
      'one', () async {
    final devices = await registerWith();
    expect(devices.registers, hasLength(1));
    expect(devices.appVersions, [null]);
  });
}
