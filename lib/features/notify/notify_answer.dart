import 'dart:async';

import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../core/pushes/device_registration.dart';
import '../../core/pushes/push_permission.dart';
import '../../core/pushes/push_providers.dart';
import '../../core/setup/notify_ask.dart';

/// Answers Allow notifications (MvpNotify). True while an answer is on
/// its way, so a second tap does nothing.
///
/// Either answer is recorded on the phone, so the screen doesn't show
/// again, and the router then fades Home in (Motion 23 on the first Home
/// after setup).
class NotifyAnswer extends Notifier<bool> {
  @override
  bool build() => false;

  /// Turn on notifications: the phone's own prompt, then Home. If pushes
  /// are allowed after it, this phone registers for them.
  Future<void> turnOn() async {
    if (state) return;
    state = true;
    PushPermissionState after;
    try {
      after = await ref.read(pushPermissionProvider).request();
    } catch (_) {
      after = PushPermissionState.askable;
    }
    await ref.read(notifyAskGateProvider.notifier).answered();
    if (after == PushPermissionState.allowed) {
      unawaited(ref.read(deviceRegistrationProvider).register());
    }
  }

  /// Not now: Home, never the phone's prompt, so the app can still ask
  /// later (set 1's build notes).
  Future<void> notNow() async {
    if (state) return;
    state = true;
    await ref.read(notifyAskGateProvider.notifier).answered();
  }
}

final notifyAnswerProvider = NotifierProvider.autoDispose<NotifyAnswer, bool>(
  NotifyAnswer.new,
);
