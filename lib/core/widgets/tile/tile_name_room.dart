import 'dart:math' as math;

import 'package:flutter/rendering.dart';
import 'package:flutter/widgets.dart';

/// Asks for at most [room] as its narrowest width, however wide its words:
/// a name on a tile two per row, so a long one ends in "…" or shrinks on
/// its tile rather than taking a row of its own (`AppPersonTile`, Add
/// expense's split tiles).
class TileNameRoom extends SingleChildRenderObjectWidget {
  const TileNameRoom({super.key, required this.room, required super.child});

  final double room;

  @override
  RenderObject createRenderObject(BuildContext context) =>
      _RenderNameRoom(room);

  @override
  void updateRenderObject(BuildContext context, RenderObject renderObject) {
    (renderObject as _RenderNameRoom).room = room;
  }
}

class _RenderNameRoom extends RenderProxyBox {
  _RenderNameRoom(this._room);

  double _room;
  set room(double value) {
    if (value == _room) return;
    _room = value;
    markNeedsLayout();
  }

  @override
  double computeMinIntrinsicWidth(double height) =>
      math.min(super.computeMinIntrinsicWidth(height), _room);
}
