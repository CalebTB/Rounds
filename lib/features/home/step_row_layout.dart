import 'dart:math' as math;

import 'package:flutter/rendering.dart';
import 'package:flutter/widgets.dart';

import '../../core/theme/theme.dart';

/// A step's words and its button (MvpHomeNew): the title, the note under
/// it, and the button at the end, centred on the two, `space-3` from them,
/// with the row's `space-3` above and below.
///
/// They sit side by side while the title fits on one line beside the
/// button; the note wraps under the title. When it doesn't, on a small
/// phone or at a large text size, the button goes under the note at the
/// start, `space-2` below, so the words keep the row's width and nothing is
/// squeezed or cut off.
///
/// Side by side, the row is as tall as the words and the space above and
/// below them, as the board draws it. The button's `tap-min` target is
/// taller than the words and reaches into that space, so the target takes
/// no room of its own and can still be tapped all over: the space is part
/// of this box.
class StepRowLayout extends MultiChildRenderObjectWidget {
  StepRowLayout({
    super.key,
    required Widget title,
    required Widget note,
    required Widget action,
  }) : super(children: [title, note, action]);

  @override
  RenderObject createRenderObject(BuildContext context) =>
      _RenderStepRow(textDirection: Directionality.of(context));

  @override
  void updateRenderObject(BuildContext context, RenderObject renderObject) {
    (renderObject as _RenderStepRow).textDirection = Directionality.of(context);
  }
}

class _Slot extends ContainerBoxParentData<RenderBox> {}

/// Where each part goes, and the size of the whole.
typedef _Arrangement = ({Size size, Offset title, Offset note, Offset action});

class _RenderStepRow extends RenderBox
    with
        ContainerRenderObjectMixin<RenderBox, _Slot>,
        RenderBoxContainerDefaultsMixin<RenderBox, _Slot> {
  _RenderStepRow({required TextDirection textDirection})
    : _textDirection = textDirection;

  static const double _gap = AppSpacing.space3;
  static const double _under = AppSpacing.space2;

  /// Above and below everything.
  static const double _ends = AppSpacing.space3;

  TextDirection _textDirection;
  set textDirection(TextDirection value) {
    if (value == _textDirection) return;
    _textDirection = value;
    markNeedsLayout();
  }

  RenderBox get _title => firstChild!;
  RenderBox get _note => childAfter(_title)!;
  RenderBox get _action => lastChild!;

  @override
  void setupParentData(RenderBox child) {
    if (child.parentData is! _Slot) child.parentData = _Slot();
  }

  /// Whether the title fits on one line beside an action [actionWidth]
  /// wide, in [width].
  bool _sideBySide(double width, double actionWidth) =>
      _title.getMaxIntrinsicWidth(double.infinity) + _gap + actionWidth <=
      width;

  @override
  double computeMinIntrinsicWidth(double height) => [
    _title,
    _note,
    _action,
  ].map((part) => part.getMinIntrinsicWidth(double.infinity)).reduce(math.max);

  @override
  double computeMaxIntrinsicWidth(double height) =>
      math.max(
        _title.getMaxIntrinsicWidth(double.infinity),
        _note.getMaxIntrinsicWidth(double.infinity),
      ) +
      _gap +
      _action.getMaxIntrinsicWidth(double.infinity);

  @override
  double computeMinIntrinsicHeight(double width) => _heightFor(width);

  @override
  double computeMaxIntrinsicHeight(double width) => _heightFor(width);

  double _heightFor(double width) {
    final actionWidth = math.min(
      _action.getMaxIntrinsicWidth(double.infinity),
      width,
    );
    final actionHeight = _action.getMinIntrinsicHeight(actionWidth);
    final side = _sideBySide(width, actionWidth);
    final wordsWidth = side ? width - _gap - actionWidth : width;
    final words =
        _title.getMinIntrinsicHeight(wordsWidth) +
        _note.getMinIntrinsicHeight(wordsWidth);
    return _height(side: side, words: words, action: actionHeight);
  }

  /// The whole height: side by side, the words with the space at both
  /// ends, which the button's target may reach into; stacked, all of it.
  static double _height({
    required bool side,
    required double words,
    required double action,
  }) => side
      ? math.max(words + _ends * 2, action)
      : _ends + words + _under + action + _ends;

  @override
  Size computeDryLayout(covariant BoxConstraints constraints) =>
      _arrange(constraints, ChildLayoutHelper.dryLayoutChild).size;

  @override
  void performLayout() {
    final plan = _arrange(constraints, ChildLayoutHelper.layoutChild);
    size = plan.size;
    (_title.parentData! as _Slot).offset = plan.title;
    (_note.parentData! as _Slot).offset = plan.note;
    (_action.parentData! as _Slot).offset = plan.action;
  }

  _Arrangement _arrange(BoxConstraints constraints, ChildLayouter layOut) {
    final width = constraints.hasBoundedWidth
        ? constraints.maxWidth
        : computeMaxIntrinsicWidth(double.infinity);
    final action = layOut(_action, BoxConstraints(maxWidth: width));
    final side = _sideBySide(width, action.width);
    final words = BoxConstraints(
      maxWidth: side ? width - _gap - action.width : width,
    );
    final title = layOut(_title, words);
    final note = layOut(_note, words);
    final wordsHeight = title.height + note.height;
    final height = _height(
      side: side,
      words: wordsHeight,
      action: action.height,
    );
    final size = constraints.constrain(Size(width, height));
    final ltr = _textDirection == TextDirection.ltr;
    double start(Size part) => ltr ? 0 : size.width - part.width;
    double end(Size part) => ltr ? size.width - part.width : 0;
    final wordsTop = side ? (size.height - wordsHeight) / 2 : _ends;
    return (
      size: size,
      title: Offset(start(title), wordsTop),
      note: Offset(start(note), wordsTop + title.height),
      action: side
          ? Offset(end(action), (size.height - action.height) / 2)
          : Offset(start(action), _ends + wordsHeight + _under),
    );
  }

  @override
  double? computeDistanceToActualBaseline(TextBaseline baseline) =>
      defaultComputeDistanceToFirstActualBaseline(baseline);

  @override
  bool hitTestChildren(BoxHitTestResult result, {required Offset position}) =>
      defaultHitTestChildren(result, position: position);

  @override
  void paint(PaintingContext context, Offset offset) =>
      defaultPaint(context, offset);
}
