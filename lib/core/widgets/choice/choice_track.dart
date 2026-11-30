import 'dart:math' as math;

import 'package:flutter/foundation.dart';
import 'package:flutter/rendering.dart';
import 'package:material_ui/material_ui.dart';

/// Lays a choice's options out inside its track (SegmentedControl README,
/// Choice and Rules) and paints the plum under the one picked.
///
/// Side by side in equal widths, [gap] apart and [padding] inside the
/// track, while every option's words fit on one line in its share. Once one
/// doesn't, as "Can't go" stops fitting a third of a small phone at a large
/// text size, they stack one under another, full width, as the rows of a
/// list, rather than the text shrinking or a word breaking.
///
/// The plum is a [pillColor] rounded rectangle, [pillRadius] at the corners,
/// under the option at [pillAt]: an option's index, or a point between two
/// as it slides from one to the next, or a little past one as it overshoots
/// on `easePop`. It shows at [pillOpacity] and [pillScale], about its
/// centre, casting [pillShadows] if any, as a view switch's raised thumb
/// does (SegmentedControl README). Only the paint changes as it moves.
///
/// A tap anywhere on the track, its padding and the gaps included, goes to
/// the nearest option, so the whole control is the tap target.
class ChoiceTrack extends MultiChildRenderObjectWidget {
  const ChoiceTrack({
    super.key,
    required List<Widget> options,
    required this.pillAt,
    required this.pillOpacity,
    required this.pillScale,
    required this.pillColor,
    required this.pillRadius,
    required this.padding,
    required this.gap,
    this.pillShadows = const [],
  }) : super(children: options);

  final double pillAt;
  final double pillOpacity;
  final double pillScale;
  final Color pillColor;
  final double pillRadius;
  final double padding;
  final double gap;
  final List<BoxShadow> pillShadows;

  @override
  RenderChoiceTrack createRenderObject(BuildContext context) =>
      RenderChoiceTrack(
        pillAt: pillAt,
        pillOpacity: pillOpacity,
        pillScale: pillScale,
        pillColor: pillColor,
        pillRadius: pillRadius,
        padding: padding,
        gap: gap,
        pillShadows: pillShadows,
      );

  @override
  void updateRenderObject(
    BuildContext context,
    RenderChoiceTrack renderObject,
  ) {
    renderObject
      ..pillAt = pillAt
      ..pillOpacity = pillOpacity
      ..pillScale = pillScale
      ..pillColor = pillColor
      ..pillRadius = pillRadius
      ..padding = padding
      ..gap = gap
      ..pillShadows = pillShadows;
  }
}

class _OptionParentData extends ContainerBoxParentData<RenderBox> {}

/// The render object behind [ChoiceTrack].
class RenderChoiceTrack extends RenderBox
    with
        ContainerRenderObjectMixin<RenderBox, _OptionParentData>,
        RenderBoxContainerDefaultsMixin<RenderBox, _OptionParentData> {
  RenderChoiceTrack({
    required double pillAt,
    required double pillOpacity,
    required double pillScale,
    required Color pillColor,
    required double pillRadius,
    required double padding,
    required double gap,
    List<BoxShadow> pillShadows = const [],
  }) : _pillShadows = pillShadows,
       _pillAt = pillAt,
       _pillOpacity = pillOpacity,
       _pillScale = pillScale,
       _pillColor = pillColor,
       _pillRadius = pillRadius,
       _padding = padding,
       _gap = gap;

  List<BoxShadow> _pillShadows;
  set pillShadows(List<BoxShadow> value) {
    if (listEquals(value, _pillShadows)) return;
    _pillShadows = value;
    markNeedsPaint();
  }

  double _pillAt;
  set pillAt(double value) {
    if (value == _pillAt) return;
    _pillAt = value;
    markNeedsPaint();
  }

  double _pillOpacity;
  set pillOpacity(double value) {
    if (value == _pillOpacity) return;
    _pillOpacity = value;
    markNeedsPaint();
  }

  double _pillScale;
  set pillScale(double value) {
    if (value == _pillScale) return;
    _pillScale = value;
    markNeedsPaint();
  }

  Color _pillColor;
  set pillColor(Color value) {
    if (value == _pillColor) return;
    _pillColor = value;
    markNeedsPaint();
  }

  double _pillRadius;
  set pillRadius(double value) {
    if (value == _pillRadius) return;
    _pillRadius = value;
    markNeedsPaint();
  }

  double _padding;
  set padding(double value) {
    if (value == _padding) return;
    _padding = value;
    markNeedsLayout();
  }

  double _gap;
  set gap(double value) {
    if (value == _gap) return;
    _gap = value;
    markNeedsLayout();
  }

  /// Whether the options are stacked, as of the last layout.
  @visibleForTesting
  bool get stacked => _stacked;
  bool _stacked = false;

  List<RenderBox> get _options => getChildrenAsList();

  @override
  void setupParentData(RenderBox child) {
    if (child.parentData is! _OptionParentData) {
      child.parentData = _OptionParentData();
    }
  }

  double _share(double width, int count) =>
      (width - 2 * _padding - (count - 1) * _gap) / count;

  /// Whether every option's words fit on one line in its share of [width].
  bool _fitsSideBySide(double width, List<RenderBox> options) {
    final share = _share(width, options.length);
    return options.every(
      (option) =>
          option.getMaxIntrinsicWidth(double.infinity) <=
          share + precisionErrorTolerance,
    );
  }

  /// The width the track takes in [constraints]: all it is given, as the
  /// boards' grid does, or its options' own when it is given no end.
  double _widthIn(BoxConstraints constraints) => constraints.hasBoundedWidth
      ? constraints.maxWidth
      : constraints.constrainWidth(computeMaxIntrinsicWidth(double.infinity));

  /// Where each option goes in a track [width] wide, each as tall as
  /// [heightOf] says an option is at a width.
  ({List<Rect> cells, bool stacked}) _arrange(
    double width,
    double Function(RenderBox option, double width) heightOf,
  ) {
    final options = _options;
    if (options.isEmpty) return (cells: const [], stacked: false);
    if (_fitsSideBySide(width, options)) {
      final share = _share(width, options.length);
      final height = options
          .map((option) => heightOf(option, share))
          .reduce(math.max);
      return (
        cells: [
          for (var i = 0; i < options.length; i++)
            Rect.fromLTWH(
              _padding + i * (share + _gap),
              _padding,
              share,
              height,
            ),
        ],
        stacked: false,
      );
    }
    final inner = width - 2 * _padding;
    final cells = <Rect>[];
    var top = _padding;
    for (final option in options) {
      final height = heightOf(option, inner);
      cells.add(Rect.fromLTWH(_padding, top, inner, height));
      top += height + _gap;
    }
    return (cells: cells, stacked: true);
  }

  Size _sizeOf(double width, List<Rect> cells, BoxConstraints constraints) {
    final bottom = cells.isEmpty ? 0.0 : cells.last.bottom;
    return constraints.constrain(Size(width, bottom + _padding));
  }

  static double _dryHeight(RenderBox option, double width) =>
      option.getDryLayout(BoxConstraints.tightFor(width: width)).height;

  @override
  Size computeDryLayout(covariant BoxConstraints constraints) {
    final width = _widthIn(constraints);
    return _sizeOf(width, _arrange(width, _dryHeight).cells, constraints);
  }

  @override
  void performLayout() {
    final width = _widthIn(constraints);
    final arranged = _arrange(width, _dryHeight);
    _stacked = arranged.stacked;
    final options = _options;
    for (var i = 0; i < options.length; i++) {
      final cell = arranged.cells[i];
      options[i].layout(BoxConstraints.tight(cell.size));
      (options[i].parentData! as _OptionParentData).offset = cell.topLeft;
    }
    size = _sizeOf(width, arranged.cells, constraints);
  }

  @override
  double computeMinIntrinsicWidth(double height) {
    // At its narrowest the options stack, each as narrow as its words.
    final widest = _options
        .map((option) => option.getMinIntrinsicWidth(double.infinity))
        .fold(0.0, math.max);
    return widest + 2 * _padding;
  }

  @override
  double computeMaxIntrinsicWidth(double height) {
    final options = _options;
    if (options.isEmpty) return 2 * _padding;
    final widest = options
        .map((option) => option.getMaxIntrinsicWidth(double.infinity))
        .reduce(math.max);
    return widest * options.length + (options.length - 1) * _gap + 2 * _padding;
  }

  double _intrinsicHeight(double width) {
    if (!width.isFinite) width = computeMaxIntrinsicWidth(double.infinity);
    final cells = _arrange(
      width,
      (option, width) => option.getMinIntrinsicHeight(width),
    ).cells;
    return (cells.isEmpty ? 0.0 : cells.last.bottom) + _padding;
  }

  @override
  double computeMinIntrinsicHeight(double width) => _intrinsicHeight(width);

  @override
  double computeMaxIntrinsicHeight(double width) => _intrinsicHeight(width);

  @override
  double? computeDistanceToActualBaseline(TextBaseline baseline) =>
      defaultComputeDistanceToFirstActualBaseline(baseline);

  /// The plum's rectangle at [_pillAt]: an option's own, or between two,
  /// or a little past one.
  Rect? _pillRect() {
    final options = _options;
    if (options.isEmpty) return null;
    Rect cell(int i) {
      final option = options[i];
      return (option.parentData! as _OptionParentData).offset & option.size;
    }

    if (options.length == 1) return cell(0);
    final from = _pillAt.floor().clamp(0, options.length - 2);
    // Rect.lerp runs on past either end, so an overshoot goes a little past
    // the option, as the board's slide does.
    return Rect.lerp(cell(from), cell(from + 1), _pillAt - from);
  }

  @override
  void paint(PaintingContext context, Offset offset) {
    final pill = _pillRect();
    if (pill != null && _pillOpacity > 0) {
      final shown = Rect.fromCenter(
        center: pill.center,
        width: pill.width * _pillScale,
        height: pill.height * _pillScale,
      ).shift(offset);
      final shape = RRect.fromRectAndRadius(
        shown,
        Radius.circular(_pillRadius * _pillScale),
      );
      final shownShare = _pillOpacity.clamp(0.0, 1.0);
      for (final shadow in _pillShadows) {
        final faded = shadow.copyWith(
          color: shadow.color.withValues(alpha: shadow.color.a * shownShare),
        );
        context.canvas.drawRRect(
          shape.shift(faded.offset).inflate(faded.spreadRadius),
          faded.toPaint(),
        );
      }
      context.canvas.drawRRect(
        shape,
        Paint()
          ..color = _pillColor.withValues(
            alpha: _pillColor.a * _pillOpacity.clamp(0.0, 1.0),
          ),
      );
    }
    defaultPaint(context, offset);
  }

  @override
  bool hitTestChildren(BoxHitTestResult result, {required Offset position}) {
    RenderBox? nearest;
    var closest = double.infinity;
    for (final option in _options) {
      final cell =
          (option.parentData! as _OptionParentData).offset & option.size;
      final dx = math.max(
        0.0,
        math.max(cell.left - position.dx, position.dx - cell.right),
      );
      final dy = math.max(
        0.0,
        math.max(cell.top - position.dy, position.dy - cell.bottom),
      );
      final distance = dx * dx + dy * dy;
      if (distance < closest) {
        closest = distance;
        nearest = option;
      }
    }
    final option = nearest;
    if (option == null) return false;
    final offset = (option.parentData! as _OptionParentData).offset;
    // Inside the nearest option, at the point of it closest to the tap.
    final local = position - offset;
    final inside = Offset(
      local.dx.clamp(
        0.0,
        math.max(0.0, option.size.width - precisionErrorTolerance),
      ),
      local.dy.clamp(
        0.0,
        math.max(0.0, option.size.height - precisionErrorTolerance),
      ),
    );
    return result.addWithPaintOffset(
      offset: offset,
      position: offset + inside,
      hitTest: (result, transformed) =>
          option.hitTest(result, position: transformed),
    );
  }
}
