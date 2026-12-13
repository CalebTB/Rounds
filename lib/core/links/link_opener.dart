/// The phone's own browser, for a wish list's link tiles (screen build
/// notes, set 9: "the tile … opens the browser"), and its browser view in
/// the app, for a guest page (Sprint 17).
///
/// Features open links through this and never through a package, so a
/// test puts a fake in its place and reads what would have been opened.
abstract interface class LinkOpener {
  /// Opens [link] in the phone's browser. True when it opened; false when
  /// the phone couldn't, and the screen says so.
  Future<bool> open(Uri link);

  /// Opens a web [link] in the phone's own browser view inside the app
  /// (Sprint 17): Safari's view on an iPhone, a Custom Tab on Android. For
  /// a page on the app's own domain, which opened outside the app would
  /// bounce straight back in. True when it opened.
  Future<bool> openInApp(Uri link);
}
