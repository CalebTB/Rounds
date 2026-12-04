import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'incoming_links.dart';
import 'link_opener.dart';
import 'no_incoming_links.dart';
import 'url_launcher_link_opener.dart';

/// What every feature opens a link through.
final linkOpenerProvider = Provider<LinkOpener>(
  (ref) => const UrlLauncherLinkOpener(),
);

/// The links that open the app (Sprint 13). `NoIncomingLinks` until
/// `main.dart` overrides it with `AppLinksIncomingLinks`, so a test that
/// builds the router doesn't reach for the phone.
final incomingLinksProvider = Provider<IncomingLinks>(
  (ref) => const NoIncomingLinks(),
);
