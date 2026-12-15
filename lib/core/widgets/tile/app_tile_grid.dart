import 'dart:math' as math;

import 'package:flutter/foundation.dart';
import 'package:flutter/rendering.dart';
import 'package:material_ui/material_ui.dart';

import '../../theme/theme.dart';

/// A short list as tiles, two per row, `space-2` apart (screen build notes,
/// set 9: "Short lists are tiles, two per row"; Motion 19 · Tile pick,
/// `grid-template-columns: repeat(2, minmax(0, 1fr))`). The tiles of a row
/// are as tall as the taller of the two, and an odd last tile takes the
/// first half of its row, as the boards' grid lays them out.
///
/// Once a tile's widest word no longer fits half the width, as a name does
/// at the largest text on a small phone, every tile takes a row of its own
/// instead, full width, rather than a word breaking or shrinking: the way
/// a choice stacks its options (`ChoiceTrack`).
///
/// [tiles] are pick tiles (`AppPersonTile`) or plain ones (`AppLinkTile`).
/// With [columns] 3 it is a row of three, as the Crew tab's Birthdays strip
/// is (MvpCrew, `repeat(3, minmax(0, 1fr))`), and stacks the same way.
/// With [matchHeights] off, a tile keeps its own height instead of taking
/// its row's, at the top of the row: the Crew tab's New circle tile beside
/// a taller circle (Caleb, Dec 14).
/// A screen reader hears the grid as one group named [semanticLabel]
/// ("People who are in"); with [exclusive], as a radio group, for tiles
/// where only one can be picked, such as Repeats or Transfer ownership.
class AppTileGrid extends StatelessWidget {
  const AppTileGrid({
    super.key,
    required this.tiles,
    this.semanticLabel,
    this.exclusive = false,
    this.columns = 2,
    this.matchHeights = true,
  });

  final List<Widget> tiles;

  /// Whether the tiles of a row are as tall as its tallest.
  final bool matchHeights;
  final String? semanticLabel;
  final bool exclusive;

  /// How many tiles sit side by side while they fit: 2, or 3.
  final int columns;

  @override
  Widget build(BuildContext context) {
    return Semantics(
      container: true,
      explicitChildNodes: true,
      role: exclusive ? SemanticsRole.radioGroup : null,
      label: semanticLabel,
      child: TileGridLayout(
        gap: AppSpacing.space2,
        columns: columns,
        matchHeights: matchHeights,
        tiles: tiles,
      ),
    );
  }
}

/// Lays [tiles] out for [AppTileGrid]: [columns] columns [gap] apart, or
/// one once a tile's narrowest width is more than a column's share.
class TileGridLayout extends MultiChildRenderObjectWidget {
  const TileGridLayout({
    super.key,
    required this.gap,
    required List<Widget> tiles,
    this.columns = 2,
    this.matchHeights = true,
  }) : assert(columns > 1),
       super(children: tiles);

  final double gap;
  final int columns;
  final bool matchHeights;

  @override
  RenderTileGrid createRenderObject(BuildContext context) => RenderTileGrid(
    gap: gap,
    columns: columns,
    matchHeights: matchHeights,
    textDirection: Directionality.of(context),
  );

  @override
  void updateRenderObject(BuildContext context, RenderTileGrid renderObject) {
    renderObject
      ..gap = gap
      ..columns = columns
      ..matchHeights = matchHeights
      ..textDirection = Directionality.of(context);
  }
}

class _CellData extends ContainerBoxParentData<RenderBox> {}

/// The render object behind [TileGridLayout].
class RenderTileGrid extends RenderBox
    with
        ContainerRenderObjectMixin<RenderBox, _CellData>,
        RenderBoxContainerDefaultsMixin<RenderBox, _CellData> {
  RenderTileGrid({
    required double gap,
    required TextDirection textDirection,
    int columns = 2,
    bool matchHeights = true,
  }) : _gap = gap,
       _columns = columns,
       _matchHeights = matchHeights,
       _textDirection = textDirection;

  /// How many tiles sit side by side while they fit.
  int _columns;
  set columns(int value) {
    if (value == _columns) return;
    _columns = value;
    markNeedsLayout();
  }

  /// Whether the tiles of a row take its tallest's height.
  bool _matchHeights;
  set matchHeights(bool value) {
    if (value == _matchHeights) return;
    _matchHeights = value;
    markNeedsLayout();
  }

  double _gap;
  set gap(double value) {
    if (value == _gap) return;
    _gap = value;
    markNeedsLayout();
  }

  TextDirection _textDirection;
  set textDirection(TextDirection value) {
    if (value == _textDirection) return;
    _textDirection = value;
    markNeedsLayout();
  }

  /// Whether every tile has a row of its own, as of the last layout.
  @visibleForTesting
  bool get stacked => _stacked;
  bool _stacked = false;

  @override
  void setupParentData(RenderBox child) {
    if (child.parentData is! _CellData) child.parentData = _CellData();
  }

  /// How many tiles sit side by side in a grid [width] wide.
  int _columnsAt(double width) {
    final share = _shareAt(width, _columns);
    final fits = getChildrenAsList().every(
      (tile) =>
          tile.getMinIntrinsicWidth(double.infinity) <=
          share + precisionErrorTolerance,
    );
    return fits ? _columns : 1;
  }

  double _shareAt(double width, int columns) =>
      (width - _gap * (columns - 1)) / columns;

  /// The rows of tiles, [columns] to a row.
  List<List<RenderBox>> _rows(int columns) {
    final tiles = getChildrenAsList();
    return [
      for (var i = 0; i < tiles.length; i += columns)
        tiles.sublist(i, math.min(i + columns, tiles.length)),
    ];
  }

  double _widthIn(BoxConstraints constraints) => constraints.hasBoundedWidth
      ? constraints.maxWidth
      : constraints.constrainWidth(computeMaxIntrinsicWidth(double.infinity));

  /// The grid's height at [width], each row as tall as [heightOf] says its
  /// tallest tile is at the share of the width a tile gets.
  double _heightAt(
    double width,
    double Function(RenderBox tile, double share) heightOf,
  ) {
    final columns = _columnsAt(width);
    final share = _shareAt(width, columns);
    final rows = _rows(columns);
    if (rows.isEmpty) return 0;
    final tallest = [
      for (final row in rows)
        row.map((tile) => heightOf(tile, share)).reduce(math.max),
    ];
    return tallest.reduce((a, b) => a + b) + _gap * (rows.length - 1);
  }

  @override
  double computeMinIntrinsicWidth(double height) => getChildrenAsList()
      .map((tile) => tile.getMinIntrinsicWidth(double.infinity))
      .fold(0, math.max);

  @override
  double computeMaxIntrinsicWidth(double height) {
    final tiles = getChildrenAsList();
    if (tiles.isEmpty) return 0;
    final widest = tiles
        .map((tile) => tile.getMaxIntrinsicWidth(double.infinity))
        .reduce(math.max);
    final across = math.min(tiles.length, _columns);
    return widest * across + _gap * (across - 1);
  }

  @override
  double computeMinIntrinsicHeight(double width) =>
      _heightAt(width, (tile, share) => tile.getMinIntrinsicHeight(share));

  @override
  double computeMaxIntrinsicHeight(double width) =>
      _heightAt(width, (tile, share) => tile.getMaxIntrinsicHeight(share));

  @override
  Size computeDryLayout(BoxConstraints constraints) {
    final width = _widthIn(constraints);
    final height = _heightAt(
      width,
      (tile, share) =>
          tile.getDryLayout(BoxConstraints.tightFor(width: share)).height,
    );
    return constraints.constrain(Size(width, height));
  }

  @override
  void performLayout() {
    final width = _widthIn(constraints);
    final columns = _columnsAt(width);
    final share = _shareAt(width, columns);
    _stacked = columns == 1 && childCount > 1;
    var top = 0.0;
    final rows = _rows(columns);
    for (final row in rows) {
      for (final tile in row) {
        tile.layout(
          BoxConstraints.tightFor(width: share),
          parentUsesSize: true,
        );
      }
      final tallest = row.map((tile) => tile.size.height).reduce(math.max);
      for (var i = 0; i < row.length; i++) {
        final tile = row[i];
        if (_matchHeights && tile.size.height != tallest) {
          tile.layout(
            BoxConstraints.tightFor(width: share, height: tallest),
            parentUsesSize: true,
          );
        }
        final start = i * (share + _gap);
        final left = _textDirection == TextDirection.rtl
            ? width - start - share
            : start;
        (tile.parentData! as _CellData).offset = Offset(left, top);
      }
      top += tallest + _gap;
    }
    final height = rows.isEmpty ? 0.0 : top - _gap;
    size = constraints.constrain(Size(width, height));
  }

  @override
  bool hitTestChildren(BoxHitTestResult result, {required Offset position}) =>
      defaultHitTestChildren(result, position: position);

  @override
  void paint(PaintingContext context, Offset offset) =>
      defaultPaint(context, offset);
}
