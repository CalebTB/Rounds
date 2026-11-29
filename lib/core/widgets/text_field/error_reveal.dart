import 'package:flutter/rendering.dart';
import 'package:flutter/widgets.dart';

import '../../theme/theme.dart';
import '../motion/reduce_motion.dart';

/// Brings a field's error line into view as it appears, so a wrong
/// password or a mistyped address is never left below the fold or behind
/// a pinned button: the field with its line when both fit, else the whole
/// line with as much of the field above it as fits, else the line from
/// its first words. It moves the page no more than that, and not at all
/// when the line is already in view.
///
/// When several fields' errors appear in the same frame, as a form sent
/// with two problems, the one highest on the page is shown: the first
/// problem, as a screen that brings its own first problem into view picks.
///
/// The page scrolls in `durationBase` on `easeSettle`; with Reduce Motion
/// on it jumps.
abstract final class ErrorReveal {
  static final _asked = <({BuildContext field, GlobalKey line})>[];

  /// Shows [line], under [field], once this frame is laid out.
  static void ask(BuildContext field, GlobalKey line) {
    if (_asked.isEmpty) {
      WidgetsBinding.instance
        ..addPostFrameCallback((_) => _reveal())
        ..ensureVisualUpdate();
    }
    _asked.add((field: field, line: line));
  }

  static void _reveal() {
    final asked = [..._asked];
    _asked.clear();
    ({BuildContext field, RenderBox whole, RenderBox line})? first;
    var firstTop = double.infinity;
    for (final (:field, :line) in asked) {
      if (!field.mounted) continue;
      final whole = field.findRenderObject();
      final lineBox = line.currentContext?.findRenderObject();
      if (whole is! RenderBox || !whole.hasSize || !whole.attached) continue;
      if (lineBox is! RenderBox || !lineBox.hasSize) continue;
      final top = whole.localToGlobal(Offset.zero).dy;
      if (top < firstTop) {
        firstTop = top;
        first = (field: field, whole: whole, line: lineBox);
      }
    }
    if (first == null) return;
    final plan = ReduceMotion.plan(
      first.field,
      duration: AppDurations.durationBase,
      curve: AppEasing.easeSettle,
    );
    first.whole.showOnScreen(
      rect: _shown(first.whole, first.line),
      duration: plan.moves ? plan.duration : Duration.zero,
      curve: plan.curve,
    );
  }

  /// The part of [whole] to show, in its own coordinates.
  static Rect _shown(RenderBox whole, RenderBox line) {
    final all = Offset.zero & whole.size;
    final RenderObject? viewport = RenderAbstractViewport.maybeOf(whole);
    if (viewport is! RenderBox) return all;
    final room = viewport.size.height;
    if (all.height <= room) return all;
    final lineTop = line.localToGlobal(Offset.zero, ancestor: whole).dy;
    final lineRect = Rect.fromLTWH(0, lineTop, all.width, line.size.height);
    if (lineRect.height <= room) {
      return Rect.fromLTRB(0, all.bottom - room, all.width, all.bottom);
    }
    return Rect.fromLTWH(0, lineRect.top, all.width, room);
  }
}
