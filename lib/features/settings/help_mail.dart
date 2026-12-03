import 'package:url_launcher/url_launcher.dart';

/// Writes an email in the phone's own mail app (build rule 5): Settings'
/// Help and contact.
abstract interface class HelpMail {
  /// Opens a new email to [address]. True when the mail app opened; false
  /// when the phone couldn't, and the screen says so.
  Future<bool> write(String address);
}

/// [HelpMail] through `url_launcher`, as a `mailto:` link.
class UrlLauncherHelpMail implements HelpMail {
  const UrlLauncherHelpMail({this.launch = _launch});

  final Future<bool> Function(Uri link) launch;

  static Future<bool> _launch(Uri link) => launchUrl(link);

  @override
  Future<bool> write(String address) async {
    try {
      return await launch(Uri(scheme: 'mailto', path: address));
    } on Exception {
      return false;
    }
  }
}
