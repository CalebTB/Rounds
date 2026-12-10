import 'package:url_launcher/url_launcher.dart';

import 'link_opener.dart';

/// Opens a link in the phone's own browser, outside the app (Caleb
/// approved `url_launcher`, Nov 29).
///
/// Only a web link opens, and an `sms:` message for Invite to group's Text
/// it (Sprint 13), which opens the phone's own Messages: anything else, as
/// `tel:`, `mailto:`, `file:` or another app's scheme, is refused before
/// it reaches the phone, and the screen says the link couldn't open.
class UrlLauncherLinkOpener implements LinkOpener {
  const UrlLauncherLinkOpener({
    this.launch = _launch,
    this.launchInApp = _launchInApp,
  });

  /// What hands a web link to the phone; a test passes its own.
  final Future<bool> Function(Uri link) launch;

  /// What opens a web link in the phone's browser view in the app.
  final Future<bool> Function(Uri link) launchInApp;

  static const _allowed = {'http', 'https', 'sms'};

  static Future<bool> _launch(Uri link) =>
      launchUrl(link, mode: LaunchMode.externalApplication);

  static Future<bool> _launchInApp(Uri link) =>
      launchUrl(link, mode: LaunchMode.inAppBrowserView);

  @override
  Future<bool> open(Uri link) async {
    if (!_allowed.contains(link.scheme.toLowerCase())) return false;
    try {
      return await launch(link);
    } on Exception {
      return false;
    }
  }

  /// Only an `https` or `http` link opens here.
  @override
  Future<bool> openInApp(Uri link) async {
    final scheme = link.scheme.toLowerCase();
    if (scheme != 'https' && scheme != 'http') return false;
    try {
      return await launchInApp(link);
    } on Exception {
      return false;
    }
  }
}
