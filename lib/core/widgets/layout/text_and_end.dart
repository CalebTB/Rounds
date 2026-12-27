import 'dart:math' as math;

import 'package:flutter/rendering.dart';
import 'package:material_ui/material_ui.dart';

import '../../theme/theme.dart';

/// Words and the part that ends them: a row's text and its trailing chip
/// or button (ListRow README, Anatomy), or a toast's message and its
/// action (Toast README).
///
/// Side by side, [beside] apart, the end part at the end and both
/// centred, as the boards draw them. When the end part would take more
/// than [endMaxShare] of the width the two share, as a chip or a button
/// does at the largest text on a small phone, or when the words' widest
/// word would not fit in the room beside it, it goes under the words
/// instead, [underGap] below them, at their start, or at the end with
/// [underAtEnd]: the way iPhone lays out its own rows at the accessibility
/// text sizes. So the words keep their room rather than being cut to "…"
/// or broken inside a word.
///
/// With [endLeads] the part comes first instead, before the words and
/// above them when they can't sit beside it, as Home's avatar stack leads
/// "3 friends joined". A null [endMaxShare] leaves the widest word alone
/// to decide.
///
/// Side by side, [topAligned] lines the two up on their tops instead of
/// their centres, so a line that comes and goes under the words, such as
/// a field's error, never moves the end part.
///
/// With [hugs] it is only as wide as its two parts, as a button's face
/// is, and centres them in the width it is given; one over the other,
/// they are centred on each other.
///
/// With [follows] the end part comes right after the words, [beside] on
/// from where they end, rather than at the far end, as a status chip
/// follows a page's title. Words that wrap take the room there is, so it
/// is at the far end after all.
///
/// [edge], if given, is laid along its top from where the words start to
/// the far end: a row's hairline, which starts where the row's text
/// starts (ListRow README), wherever the words go.
///
/// Under, the words get the height left over the end part, so a message
/// that scrolls still leaves its action on screen.
class TextAndEnd extends MultiChildRenderObjectWidget {
  TextAndEnd({
    super.key,
    required Widget text,
    required Widget end,
    Widget? edge,
    this.endMaxShare = ComponentAmounts.rowEndMaxShare,
    this.beside = AppSpacing.space3,
    this.underGap = AppSpacing.space1,
    this.underAtEnd = false,
    this.endLeads = false,
    this.topAligned = false,
    this.hugs = false,
    this.follows = false,
  }) : assert(!hugs || !follows, 'Parts that hug are already side by side'),
       super(children: [text, end, ?edge]);

  final double? endMaxShare;
  final double beside;
  final double underGap;
  final bool underAtEnd;
  final bool endLeads;
  final bool topAligned;
  final bool hugs;
  final bool follows;

  @override
  RenderObject createRenderObject(BuildContext context) => _RenderTextAndEnd(
    textDirection: Directionality.of(context),
    endMaxShare: endMaxShare,
    beside: beside,
    underGap: underGap,
    underAtEnd: underAtEnd,
    endLeads: endLeads,
    topAligned: topAligned,
    hugs: hugs,
    follows: follows,
  );

  @override
  void updateRenderObject(BuildContext context, RenderObject renderObject) {
    (renderObject as _RenderTextAndEnd)
      ..textDirection = Directionality.of(context)
      ..endMaxShare = endMaxShare
      ..beside = beside
      ..underGap = underGap
      ..underAtEnd = underAtEnd
      ..endLeads = endLeads
      ..topAligned = topAligned
      ..hugs = hugs
      ..follows = follows;
  }
}

class _Slot extends ContainerBoxParentData<RenderBox> {}

class _RenderTextAndEnd extends RenderBox
    with
        ContainerRenderObjectMixin<RenderBox, _Slot>,
        RenderBoxContainerDefaultsMixin<RenderBox, _Slot> {
  _RenderTextAndEnd({
    required TextDirection textDirection,
    required double? endMaxShare,
    required double beside,
    required double underGap,
    required bool underAtEnd,
    required bool endLeads,
    required bool topAligned,
    required bool hugs,
    required bool follows,
  }) : _textDirection = textDirection,
       _endMaxShare = endMaxShare,
       _beside = beside,
       _underGap = underGap,
       _underAtEnd = underAtEnd,
       _endLeads = endLeads,
       _topAligned = topAligned,
       _hugs = hugs,
       _follows = follows;

  TextDirection _textDirection;
  set textDirection(TextDirection value) {
    if (value == _textDirection) return;
    _textDirection = value;
    markNeedsLayout();
  }

  double? _endMaxShare;
  set endMaxShare(double? value) {
    if (value == _endMaxShare) return;
    _endMaxShare = value;
    markNeedsLayout();
  }

  double _beside;
  set beside(double value) {
    if (value == _beside) return;
    _beside = value;
    markNeedsLayout();
  }

  double _underGap;
  set underGap(double value) {
    if (value == _underGap) return;
    _underGap = value;
    markNeedsLayout();
  }

  bool _underAtEnd;
  set underAtEnd(bool value) {
    if (value == _underAtEnd) return;
    _underAtEnd = value;
    markNeedsLayout();
  }

  bool _endLeads;
  set endLeads(bool value) {
    if (value == _endLeads) return;
    _endLeads = value;
    markNeedsLayout();
  }

  bool _topAligned;
  set topAligned(bool value) {
    if (value == _topAligned) return;
    _topAligned = value;
    markNeedsLayout();
  }

  bool _hugs;
  set hugs(bool value) {
    if (value == _hugs) return;
    _hugs = value;
    markNeedsLayout();
  }

  bool _follows;
  set follows(bool value) {
    if (value == _follows) return;
    _follows = value;
    markNeedsLayout();
  }

  RenderBox get _text => firstChild!;
  RenderBox get _end => childAfter(_text)!;
  RenderBox? get _edge => childAfter(_end);

  @override
  void setupParentData(RenderBox child) {
    if (child.parentData is! _Slot) child.parentData = _Slot();
  }

  /// Whether the end part goes under the words, or over them when it
  /// leads: it would take more than its share of the width, or the room
  /// beside it is narrower than the words' widest word.
  bool _stacks(double width, double endWidth) {
    final share = _endMaxShare;
    return (share != null && endWidth > width * share) ||
        _text.getMinIntrinsicWidth(double.infinity) >
            width - endWidth - _beside;
  }

  @override
  double computeMinIntrinsicWidth(double height) => math.max(
    _text.getMinIntrinsicWidth(double.infinity),
    _end.getMinIntrinsicWidth(double.infinity),
  );

  @override
  double computeMaxIntrinsicWidth(double height) =>
      _text.getMaxIntrinsicWidth(double.infinity) +
      _beside +
      _end.getMaxIntrinsicWidth(double.infinity);

  @override
  double computeMinIntrinsicHeight(double width) =>
      _heightFor(width, (box, w) => box.getMinIntrinsicHeight(w));

  @override
  double computeMaxIntrinsicHeight(double width) =>
      _heightFor(width, (box, w) => box.getMaxIntrinsicHeight(w));

  double _heightFor(double width, double Function(RenderBox, double) height) {
    final endWidth = math.min(
      _end.getMaxIntrinsicWidth(double.infinity),
      width,
    );
    if (_stacks(width, endWidth)) {
      return height(_text, width) + _underGap + height(_end, width);
    }
    return math.max(
      height(_text, math.max(0, width - endWidth - _beside)),
      height(_end, endWidth),
    );
  }

  @override
  Size computeDryLayout(covariant BoxConstraints constraints) =>
      _layOut(constraints, dry: true);

  @override
  void performLayout() {
    size = _layOut(constraints, dry: false);
  }

  Size _layOut(BoxConstraints constraints, {required bool dry}) {
    final width = constraints.maxWidth;
    Size measure(RenderBox box, BoxConstraints given) {
      if (dry) return box.getDryLayout(given);
      box.layout(given, parentUsesSize: true);
      return box.size;
    }

    final end = measure(
      _end,
      BoxConstraints(maxWidth: width, maxHeight: constraints.maxHeight),
    );
    final stacks = _stacks(width, end.width);
    final textWidth = stacks
        ? width
        : math.max(0.0, width - end.width - _beside);
    final textRoom = stacks
        ? math.max(0.0, constraints.maxHeight - end.height - _underGap)
        : constraints.maxHeight;
    final text = measure(
      _text,
      BoxConstraints(
        // Hugging, or with the end part right after them, the words take
        // only the width their lines need.
        minWidth: _hugs || (_follows && !stacks) ? 0 : textWidth,
        maxWidth: textWidth,
        maxHeight: textRoom,
      ),
    );
    final rtl = _textDirection == TextDirection.rtl;

    if (stacks) {
      final size = constraints.constrain(
        Size(
          _hugs ? math.max(text.width, end.width) : width,
          text.height + _underGap + end.height,
        ),
      );
      if (!dry) {
        final endX = _hugs
            ? (size.width - end.width) / 2
            : rtl == _underAtEnd
            ? 0.0
            : width - end.width;
        final textX = _hugs ? (size.width - text.width) / 2 : 0.0;
        if (_endLeads) {
          _place(_end, Offset(endX, 0));
          _place(_text, Offset(textX, end.height + _underGap));
        } else {
          _place(_text, Offset(textX, 0));
          _place(_end, Offset(endX, text.height + _underGap));
        }
        _layEdge(size, textX, text.width);
      }
      return size;
    }
    final parts = end.width + _beside + text.width;
    final size = constraints.constrain(
      Size(_hugs ? parts : width, math.max(text.height, end.height)),
    );
    if (!dry) {
      // At the end, or at the start when it leads: the left in one of
      // each direction. Both centred in the height, a minimum one too,
      // or both at the top. Hugging, the two are centred together;
      // following, they are together at the start.
      final endAtLeft = rtl != _endLeads;
      final height = size.height;
      final left = _hugs
          ? (size.width - parts) / 2
          : _follows && rtl
          ? width - parts
          : 0.0;
      final right = _hugs || _follows ? left + parts : width;
      final textX = endAtLeft ? left + end.width + _beside : left;
      _place(
        _text,
        Offset(textX, _topAligned ? 0 : (height - text.height) / 2),
      );
      _place(
        _end,
        Offset(
          endAtLeft ? left : right - end.width,
          _topAligned ? 0 : (height - end.height) / 2,
        ),
      );
      _layEdge(size, textX, text.width);
    }
    return size;
  }

  /// Lays the edge along the top, from the words' start, [textX] in from
  /// the left and [textWidth] wide, to the far end: the right, or the
  /// left in a right-to-left language.
  void _layEdge(Size size, double textX, double textWidth) {
    final edge = _edge;
    if (edge == null) return;
    final rtl = _textDirection == TextDirection.rtl;
    final from = rtl ? 0.0 : textX;
    final to = rtl ? textX + textWidth : size.width;
    final span = math.max(0.0, to - from);
    edge.layout(BoxConstraints.tightFor(width: span), parentUsesSize: false);
    _place(edge, Offset(from, 0));
  }

  void _place(RenderBox child, Offset offset) =>
      (child.parentData! as _Slot).offset = offset;

  @override
  void paint(PaintingContext context, Offset offset) =>
      defaultPaint(context, offset);

  @override
  bool hitTestChildren(BoxHitTestResult result, {required Offset position}) =>
      defaultHitTestChildren(result, position: position);
}
