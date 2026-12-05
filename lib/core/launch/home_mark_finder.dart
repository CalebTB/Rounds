import 'package:material_ui/material_ui.dart';

import '../widgets/brand/brand_lockup.dart';
import '../widgets/brand/circles_mark.dart';

/// Where Home's top bar draws the mark, in [within]'s own coordinates, or
/// null when no top bar mark is laid out under [root].
///
/// Motion 2's mark lands exactly on it ("so it reads as one object
/// traveling rather than two logos swapping"). The top bar's lockup
/// (`BrandLockup`) is the one place the app draws the mark beside the
/// wordmark, so the first one laid out is Home's.
Rect? findHomeMark(BuildContext root, RenderBox within) {
  RenderBox? found;
  void visit(Element element, {required bool inLockup}) {
    if (found != null) return;
    final lockup = inLockup || element.widget is BrandLockup;
    if (lockup && element.widget is CirclesMark) {
      final box = element.renderObject;
      if (box is RenderBox && box.attached && box.hasSize) found = box;
      return;
    }
    element.visitChildElements((child) => visit(child, inLockup: lockup));
  }

  root.visitChildElements((child) => visit(child, inLockup: false));
  final box = found;
  if (box == null) return null;
  final topLeft = within.globalToLocal(box.localToGlobal(Offset.zero));
  return topLeft & box.size;
}
