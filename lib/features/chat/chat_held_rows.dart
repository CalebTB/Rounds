import 'package:flutter/foundation.dart'
    show listEquals, precisionErrorTolerance;
import 'package:flutter/rendering.dart';
import 'package:material_ui/material_ui.dart';

/// One of the thread's two lists (`ChatThreadView`), keeping the reader's
/// place as its rows change: with [holds], as while they read further up,
/// the topmost row in view stays exactly where it is when a row comes in
/// among the others, as a card does under the message it was made from,
/// however far back that is (Motion 51 · A card settles into the chat).
/// The scroll moves on by the room that came in, in the same frame.
///
/// A list keeps its rows' places by their number, not by what they are, so
/// without this a row that comes in below the view would push what is
/// being read out of place.
class ChatHeldRows extends SingleChildRenderObjectWidget {
  const ChatHeldRows({
    super.key,
    required this.rows,
    required this.holds,
    required SliverMultiBoxAdaptorWidget list,
  }) : super(child: list);

  /// The key of each row in the list, in its order.
  final List<String> rows;
  final bool holds;

  @override
  RenderSliver createRenderObject(BuildContext context) =>
      _RenderChatHeldRows(rows);

  @override
  void updateRenderObject(
    BuildContext context,
    covariant RenderSliver renderObject,
  ) => (renderObject as _RenderChatHeldRows).update(rows, holds: holds);
}

class _RenderChatHeldRows extends RenderProxySliver {
  _RenderChatHeldRows(this._rows);

  List<String> _rows;

  /// The row that stays where it is through the next layout, and how far
  /// along the list it was.
  ({String row, double at})? _held;

  RenderSliverMultiBoxAdaptor get _list =>
      child! as RenderSliverMultiBoxAdaptor;

  /// The rows are now [rows]. The list still has its places from before.
  void update(List<String> rows, {required bool holds}) {
    if (listEquals(rows, _rows)) return;
    _held = holds ? _topmost() : null;
    _rows = rows;
    markNeedsLayout();
  }

  /// The topmost row in view: the last one in the list above the anchor,
  /// which runs up, and the first in the one under it.
  ({String row, double at})? _topmost() {
    if (geometry == null) return null;
    final from = constraints.scrollOffset;
    final to = from + constraints.remainingPaintExtent;
    final runsUp = constraints.growthDirection == GrowthDirection.forward;
    ({String row, double at})? topmost;
    for (var box = _list.firstChild; box != null; box = _list.childAfter(box)) {
      final at = _list.childScrollOffset(box);
      final index = _list.indexOf(box);
      if (at == null || at >= to || index >= _rows.length) break;
      // A row ends where the next one starts.
      final next = _list.childAfter(box);
      final end = next == null ? null : _list.childScrollOffset(next);
      if (end != null && end <= from) continue;
      topmost = (row: _rows[index], at: at);
      if (!runsUp) break;
    }
    return topmost;
  }

  @override
  void performLayout() {
    super.performLayout();
    final held = _held;
    if (held == null) return;
    if (geometry!.scrollOffsetCorrection case final correction?) {
      _held = (row: held.row, at: held.at + correction);
      return;
    }
    final moved = _movedBy(held);
    if (moved == null || moved.abs() < precisionErrorTolerance) {
      _held = null;
      return;
    }
    // Laid out again from there, to see that it is back in its place.
    geometry = SliverGeometry(scrollOffsetCorrection: moved);
    _held = (row: held.row, at: held.at + moved);
  }

  /// How far [held] has moved along the list, or, when it moved past what
  /// is laid out, at least how far. Null when it is gone.
  double? _movedBy(({String row, double at}) held) {
    final index = _rows.indexOf(held.row);
    if (index < 0) return null;
    var last = -1;
    for (var box = _list.firstChild; box != null; box = _list.childAfter(box)) {
      last = _list.indexOf(box);
      if (last != index) continue;
      final at = _list.childScrollOffset(box);
      return at == null ? null : at - held.at;
    }
    if (last < 0 || last > index) return null;
    // The rows laid out reach at least this far, and it is past them.
    final reach =
        constraints.scrollOffset +
        constraints.cacheOrigin +
        constraints.remainingCacheExtent;
    return reach > held.at ? reach - held.at : null;
  }
}
