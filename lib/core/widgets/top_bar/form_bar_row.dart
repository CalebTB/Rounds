import 'dart:math' as math;

import 'package:flutter/rendering.dart';
import 'package:material_ui/material_ui.dart';

/// The form top bar's row (TopBar README, "Form or sheet"): Cancel at the
/// start, the title in the middle of the bar, and the confirming action,
/// if there is one, at the end. As the boards lay it out
/// (`grid-template-columns: 1fr auto 1fr`), the title is as wide as its
/// words and centred on the bar, and the two sides share the rest
/// equally, so it stays centred with no action too (MvpCreate's empty
/// right side).
///
/// When the title wouldn't fit between them on one line, at large text
/// sizes on a small phone, it takes a line of its own under them, centred
/// on the bar and wrapping between words, so no word of it or of Cancel is
/// broken. When even Cancel and the action can't share a line, the action
/// goes under Cancel, at the end.
class FormBarRow extends MultiChildRenderObjectWidget {
  FormBarRow({
    super.key,
    required Widget start,
    required Widget title,
    Widget? end,
  }) : super(children: [start, title, ?end]);

  @override
  RenderObject createRenderObject(BuildContext context) =>
      _RenderFormBarRow(textDirection: Directionality.of(context));

  @override
  void updateRenderObject(BuildContext context, RenderObject renderObject) {
    (renderObject as _RenderFormBarRow).textDirection = Directionality.of(
      context,
    );
  }
}

class _Slot extends ContainerBoxParentData<RenderBox> {}

/// How the three parts sit in a width.
enum _Plan {
  /// Cancel, the title and the action on one line.
  oneLine,

  /// Cancel and the action on one line, the title under them.
  titleUnder,

  /// Cancel, then the action, then the title, each on its own line.
  eachUnder,
}

class _RenderFormBarRow extends RenderBox
    with
        ContainerRenderObjectMixin<RenderBox, _Slot>,
        RenderBoxContainerDefaultsMixin<RenderBox, _Slot> {
  _RenderFormBarRow({required TextDirection textDirection})
    : _textDirection = textDirection;

  TextDirection _textDirection;
  set textDirection(TextDirection value) {
    if (value == _textDirection) return;
    _textDirection = value;
    markNeedsLayout();
  }

  RenderBox get _start => firstChild!;
  RenderBox get _title => childAfter(_start)!;
  RenderBox? get _end => childAfter(_title);

  @override
  void setupParentData(RenderBox child) {
    if (child.parentData is! _Slot) child.parentData = _Slot();
  }

  double _wide(RenderBox? box) =>
      box?.getMaxIntrinsicWidth(double.infinity) ?? 0;

  /// The width each side takes on one line: the wider of the two.
  double get _side => math.max(_wide(_start), _wide(_end));

  _Plan _planFor(double width) {
    if (_wide(_title) + 2 * _side <= width) return _Plan.oneLine;
    if (_wide(_start) + _wide(_end) <= width) return _Plan.titleUnder;
    return _Plan.eachUnder;
  }

  @override
  double computeMinIntrinsicWidth(double height) =>
      [_start, _title, ?_end].fold<double>(
        0,
        (most, box) => math.max(most, box.getMinIntrinsicWidth(height)),
      );

  @override
  double computeMaxIntrinsicWidth(double height) => _wide(_title) + 2 * _side;

  @override
  double computeMinIntrinsicHeight(double width) =>
      _heightFor(width, (box, w) => box.getMinIntrinsicHeight(w));

  @override
  double computeMaxIntrinsicHeight(double width) =>
      _heightFor(width, (box, w) => box.getMaxIntrinsicHeight(w));

  double _heightFor(double width, double Function(RenderBox, double) height) {
    final end = _end;
    final endHeight = end == null ? 0.0 : height(end, width);
    switch (_planFor(width)) {
      case _Plan.oneLine:
        return [
          height(_start, _side),
          height(_title, math.max(0, width - 2 * _side)),
          if (end != null) height(end, _side),
        ].fold<double>(0, math.max);
      case _Plan.titleUnder:
        return math.max(height(_start, width), endHeight) +
            height(_title, width);
      case _Plan.eachUnder:
        return height(_start, width) + endHeight + height(_title, width);
    }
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

    final end = _end;
    final plan = _planFor(width);
    final sideRoom = plan == _Plan.oneLine ? _side : width;
    final start = measure(_start, BoxConstraints(maxWidth: sideRoom));
    final endSize = end == null
        ? Size.zero
        : measure(end, BoxConstraints(maxWidth: sideRoom));
    final titleWidth = plan == _Plan.oneLine
        ? math.max(0.0, width - 2 * _side)
        : width;
    final title = measure(_title, BoxConstraints.tightFor(width: titleWidth));

    final double height;
    final double titleTop;
    final double endTop;
    switch (plan) {
      case _Plan.oneLine:
        height = [
          start.height,
          title.height,
          endSize.height,
        ].fold<double>(0, math.max);
        titleTop = (height - title.height) / 2;
        endTop = (height - endSize.height) / 2;
      case _Plan.titleUnder:
        final top = math.max(start.height, endSize.height);
        height = top + title.height;
        titleTop = top;
        endTop = (top - endSize.height) / 2;
      case _Plan.eachUnder:
        height = start.height + endSize.height + title.height;
        titleTop = start.height + endSize.height;
        endTop = start.height;
    }
    final size = constraints.constrain(Size(width, height));
    if (!dry) {
      final rtl = _textDirection == TextDirection.rtl;
      double fromStart(double x, double w) => rtl ? size.width - x - w : x;
      final startTop = plan == _Plan.titleUnder
          ? (titleTop - start.height) / 2
          : plan == _Plan.oneLine
          ? (height - start.height) / 2
          : 0.0;
      _place(_start, Offset(fromStart(0, start.width), startTop));
      if (end != null) {
        _place(
          end,
          Offset(fromStart(size.width - endSize.width, endSize.width), endTop),
        );
      }
      final titleX = plan == _Plan.oneLine ? _side : 0.0;
      _place(_title, Offset(fromStart(titleX, title.width), titleTop));
    }
    return size;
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
