import 'package:app_links/app_links.dart';

import 'incoming_links.dart';

/// The phone's links, through `app_links`: the link that started the app,
/// and each one that opens it after that. `main.dart` puts it in place.
class AppLinksIncomingLinks implements IncomingLinks {
  AppLinksIncomingLinks([AppLinks? links]) : _links = links ?? AppLinks();

  final AppLinks _links;

  @override
  Future<Uri?> initial() => _links.getInitialLink();

  @override
  Stream<Uri> get later => _links.uriLinkStream;
}
