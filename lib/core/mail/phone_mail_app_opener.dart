import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';
import 'package:url_launcher/url_launcher.dart';

import 'mail_app_opener.dart';

/// Opens the phone's own mail app, with no package of its own (Sprint 4,
/// decision 9):
///
/// - on iPhone, Mail, by its `message://` address through `url_launcher`,
///   which the app already has. Opening an address needs no
///   `LSApplicationQueriesSchemes`; only asking first whether it can be
///   opened would, and this doesn't ask.
/// - on Android, the email app the person has picked, through
///   [channel]: `MainActivity.kt` starts
///   `Intent.makeMainSelectorActivity(ACTION_MAIN, CATEGORY_APP_EMAIL)`.
///
/// Anywhere else, or when the phone refuses, it says it couldn't.
class PhoneMailAppOpener implements MailAppOpener {
  const PhoneMailAppOpener({
    this.launch = _launch,
    this.channel = mailChannel,
    this.platform,
  });

  /// What hands Mail's address to iPhone; a test passes its own.
  final Future<bool> Function(Uri address) launch;

  /// The Android side, in `MainActivity.kt`.
  final MethodChannel channel;

  /// The phone's platform; null for the one the app runs on.
  final TargetPlatform? platform;

  /// The channel `MainActivity.kt` answers on, and its one method.
  static const mailChannel = MethodChannel('rounds/mail_app');
  static const openMethod = 'openMailApp';

  /// Mail's own address on iPhone: it opens at the inbox.
  static final mailAddress = Uri.parse('message://');

  static Future<bool> _launch(Uri address) =>
      launchUrl(address, mode: LaunchMode.externalApplication);

  @override
  Future<bool> open() async {
    try {
      switch (platform ?? defaultTargetPlatform) {
        case TargetPlatform.iOS:
          return await launch(mailAddress);
        case TargetPlatform.android:
          return await channel.invokeMethod<bool>(openMethod) ?? false;
        case TargetPlatform.fuchsia ||
            TargetPlatform.linux ||
            TargetPlatform.macOS ||
            TargetPlatform.windows:
          return false;
      }
    } on PlatformException {
      return false;
    } on MissingPluginException {
      return false;
    }
  }
}
