/// The strokes thicker than the 1px default edge.
///
/// Hand-written: the tokens don't name strokes. design/README.md: "1px to
/// 4px values are hairlines and icon strokes." A 1px edge is Flutter's
/// default `BorderSide` width and is never written.
abstract final class Hairlines {
  /// The ring inside a text field (TextField README, "a 2px inner ring"),
  /// and the ring around an avatar in a stack and around a coral dot
  /// (Avatar README, "a 2px ring"; TabBar and Button previews).
  static const double ring = 2;

  /// The coral bar along the bottom of an Undo toast (Toast README, "A
  /// 3px coral bar").
  static const double drain = 3;

  /// The caret in the code box being typed in (Motion 4 · Code entry,
  /// `.m-caret`, `width: 2px`).
  static const double caret = 2;
}
