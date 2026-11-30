import 'dart:math' as math;

import 'package:flutter/rendering.dart';
import 'package:material_ui/material_ui.dart';

import '../../theme/theme.dart';

/// A small target that takes taps from a `tap-min` square around it
/// without being laid out any bigger: a tappable chip, drawn `chip-md` or
/// `chip-sm` tall (Chip README, "Give it a `tap-min` target"), that must
/// not make the card it sits in taller than the board draws it.
///
/// A tap that lands within `tap-min` of the target's middle, but outside
/// it, reaches [child] at its middle, as Flutter's own padded tap targets
/// do. Flutter only offers a tap to a box that holds it, so on its own the
/// slop reaches only as far as the boxes around it; inside a
/// [TapSlopScope] (every `AppCard` is one) it reaches past them, to the
/// scope's edge.
class TapSlop extends SingleChildRenderObjectWidget {
  const TapSlop({super.key, required Widget super.child});

  @override
  RenderObject createRenderObject(BuildContext context) =>
      _RenderTapSlop(_SlopTargets.of(context));

  @override
  void updateRenderObject(BuildContext context, RenderObject renderObject) {
    (renderObject as _RenderTapSlop).targets = _SlopTargets.of(context);
  }
}

/// Where a [TapSlop]'s slop may reach past the boxes around it: a tap in
/// the scope that lands in the slop of a target inside it goes to that
/// target first.
class TapSlopScope extends StatefulWidget {
  const TapSlopScope({super.key, required this.child});

  final Widget child;

  @override
  State<TapSlopScope> createState() => _TapSlopScopeState();
}

class _TapSlopScopeState extends State<TapSlopScope> {
  final _targets = _SlopTargetList();

  @override
  Widget build(BuildContext context) => _SlopTargets(
    targets: _targets,
    child: _SlopScopeBox(targets: _targets, child: widget.child),
  );
}

/// The targets inside one scope, as they are attached.
class _SlopTargetList {
  final List<_RenderTapSlop> boxes = [];
}

class _SlopTargets extends InheritedWidget {
  const _SlopTargets({required this.targets, required super.child});

  final _SlopTargetList targets;

  static _SlopTargetList? of(BuildContext context) =>
      context.dependOnInheritedWidgetOfExactType<_SlopTargets>()?.targets;

  @override
  bool updateShouldNotify(_SlopTargets oldWidget) =>
      targets != oldWidget.targets;
}

class _RenderTapSlop extends RenderProxyBox {
  _RenderTapSlop(this._targets);

  _SlopTargetList? _targets;
  set targets(_SlopTargetList? value) {
    if (value == _targets) return;
    if (attached) _targets?.boxes.remove(this);
    _targets = value;
    if (attached) _targets?.boxes.add(this);
  }

  @override
  void attach(PipelineOwner owner) {
    super.attach(owner);
    _targets?.boxes.add(this);
  }

  @override
  void detach() {
    _targets?.boxes.remove(this);
    super.detach();
  }

  /// The `tap-min` square around the middle, or the box where it is
  /// bigger.
  Rect get _area => Rect.fromCenter(
    center: size.center(Offset.zero),
    width: math.max(size.width, AppSizes.tapMin),
    height: math.max(size.height, AppSizes.tapMin),
  );

  /// Takes a tap at [position], in this box's own coordinates, when it
  /// lands in the slop, handing it to the child inside its box.
  bool hitTestSlop(BoxHitTestResult result, Offset position) {
    final child = this.child;
    if (child == null || !hasSize || !_area.contains(position)) return false;
    final at = size.contains(position) ? position : size.center(Offset.zero);
    if (!child.hitTest(result, position: at)) return false;
    result.add(BoxHitTestEntry(this, position));
    return true;
  }

  @override
  bool hitTest(BoxHitTestResult result, {required Offset position}) =>
      super.hitTest(result, position: position) ||
      hitTestSlop(result, position);
}

class _SlopScopeBox extends SingleChildRenderObjectWidget {
  const _SlopScopeBox({required this.targets, required super.child});

  final _SlopTargetList targets;

  @override
  RenderObject createRenderObject(BuildContext context) =>
      _RenderSlopScope(targets);

  @override
  void updateRenderObject(BuildContext context, RenderObject renderObject) {
    (renderObject as _RenderSlopScope).targets = targets;
  }
}

class _RenderSlopScope extends RenderProxyBox {
  _RenderSlopScope(this.targets);

  _SlopTargetList targets;

  /// Whether a tap may reach [target] at all: nothing between it and the
  /// scope ignores taps or hides it.
  bool _reachable(RenderObject target) {
    for (var node = target.parent; node != null; node = node.parent) {
      if (identical(node, this)) return true;
      if (node is RenderIgnorePointer && node.ignoring) return false;
      if (node is RenderAbsorbPointer && node.absorbing) return false;
      if (node is RenderOffstage && node.offstage) return false;
    }
    return false;
  }

  @override
  bool hitTest(BoxHitTestResult result, {required Offset position}) {
    for (final target in targets.boxes.reversed) {
      if (!target.attached || !target.hasSize || !_reachable(target)) {
        continue;
      }
      final hit = result.addWithPaintTransform(
        transform: target.getTransformTo(this),
        position: position,
        hitTest: (result, local) => target.hitTestSlop(result, local),
      );
      if (hit) {
        result.add(BoxHitTestEntry(this, position));
        return true;
      }
    }
    return super.hitTest(result, position: position);
  }
}
