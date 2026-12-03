import 'package:flutter/services.dart';
import 'package:permission_handler/permission_handler.dart';

import 'push_permission.dart';

/// The phone's own notification permission, through `permission_handler`
/// (Sprint 6, decision 1).
///
/// - iPhone: not asked yet reads as denied, and askable; once someone says
///   Don't Allow it reads as permanently denied, and only Settings can turn
///   it on.
/// - Android 13 and later: the same, from POST_NOTIFICATIONS. Android can't
///   tell a status check "never asked" from "said no twice", so both read
///   askable; a request after the second no comes back at once, with no
///   prompt, as permanently denied.
/// - Older Android has no prompt: notifications are on unless turned off in
///   Settings, which reads as denied. Asking then shows nothing and comes
///   back as it was.
class PhonePushPermission implements PushPermission {
  const PhonePushPermission();

  @override
  Future<PushPermissionState> status() =>
      _read(() => Permission.notification.status);

  @override
  Future<PushPermissionState> request() =>
      _read(() => Permission.notification.request());

  @override
  Future<void> openSettings() async {
    try {
      await openAppSettings();
    } on PlatformException {
      // Nothing to open: the banner stays.
    } on MissingPluginException {
      // Nothing to open: the banner stays.
    }
  }

  /// The phone's answer, or askable when it gives none (no plugin, as in a
  /// widget test), so nothing is shown that can't be undone.
  static Future<PushPermissionState> _read(
    Future<PermissionStatus> Function() ask,
  ) async {
    try {
      return pushPermissionStateOf(await ask());
    } on PlatformException {
      return PushPermissionState.askable;
    } on MissingPluginException {
      return PushPermissionState.askable;
    }
  }
}

/// What the phone's [status] means for pushes. Provisional (iPhone's quiet
/// delivery) and limited count as allowed: pushes arrive.
PushPermissionState pushPermissionStateOf(PermissionStatus status) =>
    switch (status) {
      PermissionStatus.granted ||
      PermissionStatus.provisional ||
      PermissionStatus.limited => PushPermissionState.allowed,
      PermissionStatus.denied => PushPermissionState.askable,
      PermissionStatus.permanentlyDenied ||
      PermissionStatus.restricted => PushPermissionState.blocked,
    };
