import 'dart:math' as math;

import 'package:flutter/rendering.dart';
import 'package:material_ui/material_ui.dart';

import '../../theme/theme.dart';
import '../motion/reduce_motion.dart';

/// Room for an open iPhone wheel under what a form scrolls, as the
/// keyboard gets room: wrap the form's scrolling content in it.
///
/// While a wheel opened from a field inside it is open, it adds the
/// wheel's height of space after the content, so the form can scroll as
/// far as it needs to, and scrolls the field the wheel fills up above the
/// wheel, `space-4` clear of it: the fields it fills together, given as
/// `around`, when they fit, or else the field tapped. The space goes again
/// when the wheel closes. What the form pins under its content stays under
/// the wheel, which nothing can be tapped through while it is open.
class WheelRoom extends StatefulWidget {
  const WheelRoom({super.key, required this.child});

  final Widget child;

  /// The room around [context], if a form gave it one.
  static WheelRoomState? maybeOf(BuildContext context) =>
      context.findAncestorStateOfType<WheelRoomState>();

  @override
  State<WheelRoom> createState() => WheelRoomState();
}

class WheelRoomState extends State<WheelRoom> {
  double _wheel = 0;
  bool _open = false;
  BuildContext? _field;
  BuildContext? _around;

  /// The wheel is opening from [field], filling [around] with it.
  void wheelOpened(BuildContext field, BuildContext? around) {
    _open = true;
    _field = field;
    _around = around;
  }

  /// The open wheel's height, as it lays out.
  void wheelHeight(double height) {
    if (!_open || height == _wheel) return;
    _wheel = height;
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted) return;
      setState(() {});
      WidgetsBinding.instance.addPostFrameCallback((_) => _keepInView());
    });
  }

  void wheelClosed() {
    _open = false;
    _field = null;
    _around = null;
    if (_wheel == 0) return;
    _wheel = 0;
    if (mounted) setState(() {});
  }

  /// Scrolls the field the wheel fills into view above the wheel.
  void _keepInView() {
    final field = _field;
    if (!mounted || !_open || field == null || !field.mounted) return;
    final scrollable = Scrollable.maybeOf(field);
    final view = scrollable?.context.findRenderObject();
    if (scrollable == null || view is! RenderBox || !view.hasSize) return;
    final top = view.localToGlobal(Offset.zero).dy;
    final bottom =
        MediaQuery.sizeOf(context).height - _wheel - AppSpacing.space4;
    var part = _rectOf(field);
    final around = _around;
    if (around != null && around.mounted) {
      final whole = _rectOf(around);
      if (whole.height <= bottom - top) part = whole;
    }
    final double shift;
    if (part.bottom > bottom) {
      // Up until its bottom clears the wheel, but never its top out of view.
      shift = math.min(part.bottom - bottom, part.top - top);
    } else if (part.top < top) {
      shift = part.top - top;
    } else {
      return;
    }
    final position = scrollable.position;
    final to = (position.pixels + shift).clamp(
      position.minScrollExtent,
      position.maxScrollExtent,
    );
    final plan = ReduceMotion.plan(
      context,
      duration: AppDurations.durationBase,
      curve: AppEasing.easeSettle,
    );
    if (plan.moves) {
      position.animateTo(to, duration: plan.duration, curve: plan.curve);
    } else {
      position.jumpTo(to);
    }
  }

  static Rect _rectOf(BuildContext part) {
    final box = part.findRenderObject()! as RenderBox;
    return box.localToGlobal(Offset.zero) & box.size;
  }

  @override
  Widget build(BuildContext context) => Column(
    mainAxisSize: MainAxisSize.min,
    crossAxisAlignment: CrossAxisAlignment.stretch,
    children: [
      widget.child,
      SizedBox(height: _wheel),
    ],
  );
}

/// Tells the open wheel's room its height: the wheel's own frame reports
/// through it (`WheelPopup`).
class WheelHeight extends InheritedWidget {
  const WheelHeight({super.key, required this.onHeight, required super.child});

  final ValueChanged<double>? onHeight;

  /// [child], reporting its height after each layout to the room the open
  /// wheel was given, if any.
  static Widget report(BuildContext context, Widget child) {
    final onHeight = context
        .dependOnInheritedWidgetOfExactType<WheelHeight>()
        ?.onHeight;
    return onHeight == null
        ? child
        : _ReportsHeight(onHeight: onHeight, child: child);
  }

  @override
  bool updateShouldNotify(WheelHeight oldWidget) =>
      oldWidget.onHeight != onHeight;
}

/// Lays [child] out as it is given, and passes on its height.
class _ReportsHeight extends SingleChildRenderObjectWidget {
  const _ReportsHeight({required this.onHeight, required super.child});

  final ValueChanged<double> onHeight;

  @override
  RenderObject createRenderObject(BuildContext context) =>
      _RenderReportsHeight(onHeight);

  @override
  void updateRenderObject(BuildContext context, RenderObject renderObject) {
    (renderObject as _RenderReportsHeight).onHeight = onHeight;
  }
}

class _RenderReportsHeight extends RenderProxyBox {
  _RenderReportsHeight(this.onHeight);

  ValueChanged<double> onHeight;

  @override
  void performLayout() {
    super.performLayout();
    onHeight(size.height);
  }
}
