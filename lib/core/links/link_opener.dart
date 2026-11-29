/// The phone's own browser, for a wish list's link tiles (screen build
/// notes, set 9: "the tile … opens the browser").
///
/// Features open links through this and never through a package, so a
/// test puts a fake in its place and reads what would have been opened.
abstract interface class LinkOpener {
  /// Opens [link] in the phone's browser. True when it opened; false when
  /// the phone couldn't, and the screen says so.
  Future<bool> open(Uri link);
}
