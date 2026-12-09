import 'package:material_ui/material_ui.dart';

/// Hand-written: the tokens don't name it. With the phone's Bold Text on,
/// Flutter's `Text` draws every style at `FontWeight.bold`; this is the
/// same change, for code that measures text before it is drawn
/// (`AppChip.widthOf`).
extension BoldText on TextStyle {
  /// This style as `Text` draws it with Bold Text on.
  TextStyle get withBoldText =>
      merge(const TextStyle(fontWeight: FontWeight.bold));
}
