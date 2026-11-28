import 'dart:math' as math;

import 'package:flutter/rendering.dart';
import 'package:material_ui/material_ui.dart';

import '../../core/theme/theme.dart';

/// Lays out Invite to group's Code row: the [label], the [code] and [copy],
/// with [room], the widest a code can be, laid out but never shown.
///
/// On one line when there is room: the label at the start, the code and
/// Copy together at the end, `space-3` apart. Otherwise the label on its
/// own line and the code and Copy under it, from the start; and when those
/// don't fit side by side either, Copy under the code, `space-1` below.
/// Each line is as tall as its tallest part, the parts centred on it.
///
/// Whether the parts fit is decided with [room], not the code itself. So
/// the row wraps the same way for every code and for the skeleton before
/// it, and nothing moves when the code lands; the code is still placed at
/// its own width, right beside Copy.
class InviteCodeLayout extends MultiChildRenderObjectWidget {
  InviteCodeLayout({
    super.key,
    required Widget label,
    required Widget code,
    required Widget copy,
    required Widget room,
  }) : super(children: [label, code, copy, room]);

  @override
  RenderObject createRenderObject(BuildContext context) =>
      RenderInviteCodeLayout(Directionality.of(context));

  @override
  void updateRenderObject(
    BuildContext context,
    RenderInviteCodeLayout renderObject,
  ) {
    renderObject.textDirection = Directionality.of(context);
  }
}

class _Slot extends ContainerBoxParentData<RenderBox> {}

/// Where each part goes, in the order label, code, copy, room.
typedef _Plan = ({Size size, List<Offset> offsets});

/// The render box behind [InviteCodeLayout].
class RenderInviteCodeLayout extends RenderBox
    with
        ContainerRenderObjectMixin<RenderBox, _Slot>,
        RenderBoxContainerDefaultsMixin<RenderBox, _Slot> {
  RenderInviteCodeLayout(this._textDirection);

  static const double _gap = AppSpacing.space3;
  static const double _copyUnder = AppSpacing.space1;

  TextDirection _textDirection;
  set textDirection(TextDirection value) {
    if (value == _textDirection) return;
    _textDirection = value;
    markNeedsLayout();
  }

  @override
  void setupParentData(RenderBox child) {
    if (child.parentData is! _Slot) child.parentData = _Slot();
  }

  @override
  void performLayout() {
    final parts = getChildrenAsList();
    final plan = _arrange(constraints, (part, loose) {
      part.layout(loose, parentUsesSize: true);
      return part.size;
    });
    size = plan.size;
    for (var i = 0; i < parts.length; i++) {
      (parts[i].parentData! as _Slot).offset = plan.offsets[i];
    }
  }

  @override
  Size computeDryLayout(BoxConstraints constraints) =>
      _arrange(constraints, (part, loose) => part.getDryLayout(loose)).size;

  _Plan _arrange(
    BoxConstraints constraints,
    Size Function(RenderBox part, BoxConstraints loose) sizeOf,
  ) {
    final loose = constraints.loosen();
    final sizes = [for (final part in getChildrenAsList()) sizeOf(part, loose)];
    final [label, code, copy, room] = sizes;
    final pair = math.max(code.width, room.width) + _gap + copy.width;
    final oneLine = label.width + _gap + pair;
    final width = constraints.hasBoundedWidth ? constraints.maxWidth : oneLine;

    final double height;
    final Offset labelAt, codeAt, copyAt;
    if (oneLine <= width) {
      height = _tallest([label, code, copy]);
      labelAt = Offset(0, (height - label.height) / 2);
      copyAt = Offset(width - copy.width, (height - copy.height) / 2);
      codeAt = Offset(
        copyAt.dx - _gap - code.width,
        (height - code.height) / 2,
      );
    } else if (pair <= width) {
      final line = _tallest([code, copy]);
      height = label.height + line;
      labelAt = Offset.zero;
      codeAt = Offset(0, label.height + (line - code.height) / 2);
      copyAt = Offset(
        code.width + _gap,
        label.height + (line - copy.height) / 2,
      );
    } else {
      height = label.height + code.height + _copyUnder + copy.height;
      labelAt = Offset.zero;
      codeAt = Offset(0, label.height);
      copyAt = Offset(0, label.height + code.height + _copyUnder);
    }

    final size = constraints.constrain(Size(width, height));
    final down = (size.height - height) / 2;
    Offset place(Offset at, Size part) => Offset(
      _textDirection == TextDirection.rtl
          ? size.width - at.dx - part.width
          : at.dx,
      at.dy + down,
    );
    return (
      size: size,
      offsets: [
        place(labelAt, label),
        place(codeAt, code),
        place(copyAt, copy),
        place(Offset.zero, room),
      ],
    );
  }

  static double _tallest(List<Size> sizes) =>
      sizes.map((size) => size.height).reduce(math.max);

  @override
  double computeMinIntrinsicWidth(double height) {
    final [label, code, copy, room] = getChildrenAsList();
    return [
      label.getMinIntrinsicWidth(height),
      code.getMaxIntrinsicWidth(height),
      room.getMaxIntrinsicWidth(height),
      copy.getMaxIntrinsicWidth(height),
    ].reduce(math.max);
  }

  @override
  double computeMaxIntrinsicWidth(double height) {
    final [label, code, copy, room] = getChildrenAsList();
    return label.getMaxIntrinsicWidth(height) +
        _gap +
        math.max(
          code.getMaxIntrinsicWidth(height),
          room.getMaxIntrinsicWidth(height),
        ) +
        _gap +
        copy.getMaxIntrinsicWidth(height);
  }

  @override
  double computeMinIntrinsicHeight(double width) =>
      computeDryLayout(BoxConstraints(maxWidth: width)).height;

  @override
  double computeMaxIntrinsicHeight(double width) =>
      computeMinIntrinsicHeight(width);

  @override
  void paint(PaintingContext context, Offset offset) =>
      defaultPaint(context, offset);

  @override
  bool hitTestChildren(BoxHitTestResult result, {required Offset position}) =>
      defaultHitTestChildren(result, position: position);
}
