import 'link_opener.dart';

/// A link opener for while the app has no way to reach the phone's
/// browser: every link fails to open, so the screen says it couldn't.
///
/// Opening the browser takes a plugin (`url_launcher`), which isn't one of
/// the approved packages yet. When it is, a `UrlLauncherLinkOpener` takes
/// this one's place in `linkOpenerProvider` and nothing else changes.
class UnavailableLinkOpener implements LinkOpener {
  const UnavailableLinkOpener();

  @override
  Future<bool> open(Uri link) async => false;
}
