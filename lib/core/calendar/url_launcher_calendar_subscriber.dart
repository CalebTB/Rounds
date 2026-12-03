import 'package:url_launcher/url_launcher.dart';

import 'calendar_subscriber.dart';

/// Hands a `webcal://` link to the phone, outside the app, with
/// `url_launcher` (Caleb approved it, Nov 29).
///
/// Only a `webcal` link goes: anything else is refused before it reaches
/// the phone, so this can't be used to open some other app's scheme.
class UrlLauncherCalendarSubscriber implements CalendarSubscriber {
  const UrlLauncherCalendarSubscriber({this.launch = _launch});

  /// What hands the link to the phone; a test passes its own.
  final Future<bool> Function(Uri link) launch;

  static const _scheme = 'webcal';

  static Future<bool> _launch(Uri link) =>
      launchUrl(link, mode: LaunchMode.externalApplication);

  @override
  Future<bool> subscribe(Uri webcal) async {
    if (webcal.scheme.toLowerCase() != _scheme) return false;
    try {
      return await launch(webcal);
    } on Exception {
      return false;
    }
  }
}
