import 'dart:async';

import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../clock/phone_zone_name.dart';
import '../clock/time_zone_provider.dart';
import '../setup/setup_gate.dart';
import '../setup/setup_stage.dart';
import '../theme/timing.dart';
import 'device_repository.dart';
import 'push_messages.dart';
import 'push_permission.dart';
import 'push_providers.dart';

/// Keeps this phone's push token on the server for whoever is signed in
/// ("Each phone registers for pushes along with its time zone").
///
/// It registers once the person is set up ([SetupStage.ready]) with pushes
/// allowed, again each time the app comes back to the front, since the
/// phone may have moved zone or had pushes turned on in Settings, and
/// again when the push service hands the phone a new token. Allow
/// notifications registers too, once pushes are turned on there.
///
/// Before signing out, [forget] takes the token off the person, so the
/// next one on this phone gets none of their pushes.
///
/// With no push service (`NoPushMessages`) there is no token, so it sends
/// nothing. A register or forget that fails is let go: the next open tries
/// again, and signing out goes on regardless.
class DeviceRegistration {
  DeviceRegistration({
    required PushMessages messages,
    required PushPermission permission,
    required DeviceRepository devices,
    required PhoneZoneName zoneName,
    required bool Function() ready,
  }) : _messages = messages,
       _permission = permission,
       _devices = devices,
       _zoneName = zoneName,
       _ready = ready;

  final PushMessages _messages;
  final PushPermission _permission;
  final DeviceRepository _devices;
  final PhoneZoneName _zoneName;
  final bool Function() _ready;

  /// The zone the server writes times in when the phone can't name its
  /// own, as it does for an event made without one.
  static const fallbackZone = 'UTC';

  /// Registers this phone for the signed-in person, when they are set up
  /// and pushes are allowed: with [token] when the push service just gave
  /// one, otherwise the phone's current one.
  Future<void> register({String? token}) async {
    try {
      if (!_ready()) return;
      if (await _permission.status() != PushPermissionState.allowed) return;
      final current = token ?? await _messages.token();
      if (current == null || !_ready()) return;
      await _devices.register(
        token: current,
        platform: _messages.platform,
        timeZone: await _zoneName.read() ?? fallbackZone,
      );
    } catch (_) {
      // Tried again at the next open.
    }
  }

  /// The app came back to the front.
  Future<void> resumed() => register();

  /// Takes this phone's token off the signed-in person, before they sign
  /// out. Never fails, and gives up after the loading wait, so signing out
  /// is never held up by it.
  Future<void> forget() async {
    try {
      final token = await _messages.token();
      if (token == null) return;
      await _devices.forget(token).timeout(LoadingTiming.giveUpAfter);
    } catch (_) {
      // Signing out goes on.
    }
  }
}

/// The app's one [DeviceRegistration], running for as long as the app
/// does: the app root keeps it alive and tells it when the app resumes.
final deviceRegistrationProvider = Provider<DeviceRegistration>((ref) {
  final messages = ref.watch(pushMessagesProvider);
  final registration = DeviceRegistration(
    messages: messages,
    permission: ref.watch(pushPermissionProvider),
    devices: ref.watch(deviceRepositoryProvider),
    zoneName: ref.watch(phoneZoneNameProvider),
    ready: () => ref.read(setupStageProvider) == SetupStage.ready,
  );
  ref.listen(setupStageProvider.select((stage) => stage == SetupStage.ready), (
    _,
    ready,
  ) {
    if (ready) unawaited(registration.register());
  }, fireImmediately: true);
  final changes = messages.tokenChanges.listen(
    (token) => unawaited(registration.register(token: token)),
  );
  ref.onDispose(changes.cancel);
  return registration;
});
