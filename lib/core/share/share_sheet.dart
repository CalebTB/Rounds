import 'dart:ui' show Rect;

/// The phone's own share sheet (decision 11).
///
/// Features share through this and never through the package, so a test
/// puts a fake in its place and reads what would have been shared.
abstract interface class ShareSheet {
  /// Opens the share sheet with [text]. [origin] is the button it opens
  /// from, in global coordinates: an iPad points its popover at it, and a
  /// phone ignores it.
  Future<void> shareText(String text, {Rect? origin});
}
