import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../core/pushes/device_registration.dart';
import '../../core/pushes/push_permission.dart';
import '../../core/pushes/push_providers.dart';

/// Where the phone's notification permission stands, as Settings' banner
/// reads it (MvpSettingsOff). The banner reads it again each time the app
/// comes back to the front, as after the phone's Settings.
final pushPermissionStateProvider =
    FutureProvider.autoDispose<PushPermissionState>(
      (ref) => ref.watch(pushPermissionProvider).status(),
    );

/// The banner's Turn on (Sprint 11, decision 9): the phone's own prompt
/// when it can still be shown, as after Not now, and this phone registers
/// for pushes once they are allowed; otherwise the phone's Settings for
/// Rounds, where the app registers when it comes back (`DeviceRegistration
/// .resumed`).
Future<void> turnOnPushes({
  required PushPermission permission,
  required DeviceRegistration devices,
}) async {
  switch (await permission.status()) {
    case PushPermissionState.allowed:
      await devices.register();
    case PushPermissionState.askable:
      if (await permission.request() == PushPermissionState.allowed) {
        await devices.register();
      }
    case PushPermissionState.blocked:
      await permission.openSettings();
  }
}
