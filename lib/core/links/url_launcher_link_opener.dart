import 'package:url_launcher/url_launcher.dart';

import 'link_opener.dart';

/// Opens a link in the phone's own browser, outside the app (Caleb
/// approved `url_launcher`, Nov 29).
class UrlLauncherLinkOpener implements LinkOpener {
  const UrlLauncherLinkOpener();

  @override
  Future<bool> open(Uri link) async {
    try {
      return await launchUrl(link, mode: LaunchMode.externalApplication);
    } on Exception {
      return false;
    }
  }
}
