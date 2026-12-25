import 'package:rounds/core/links/link_opener.dart';

/// The phone's browser in a test: it records each link asked for and
/// opens it, unless [opens] is false.
class FakeLinkOpener implements LinkOpener {
  bool opens = true;
  final opened = <Uri>[];

  /// The links opened in the browser view inside the app (Sprint 17).
  final openedInApp = <Uri>[];

  @override
  Future<bool> open(Uri link) async {
    opened.add(link);
    return opens;
  }

  @override
  Future<bool> openInApp(Uri link) async {
    openedInApp.add(link);
    return opens;
  }
}
