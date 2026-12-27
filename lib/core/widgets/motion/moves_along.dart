import 'package:flutter/rendering.dart';
import 'package:flutter/widgets.dart';

import '../../theme/theme.dart';
import 'reduce_motion.dart';

/// Lets [child] glide to its new place when the layout round it moves it,
/// as an Add tile moves along when a new tile takes its place (Motion 75 ·
/// Up to 10 days, A longer wishlist: "Add moves along"): it slides from
/// where it was to where it is now on `easeSettle` in `durationBase`.
///
/// Put it straight in the list that places it (a `Wrap`, an
/// `AppTileGrid`), with a key, so it is the same tile before and after.
/// It moves only for a change of place inside that list: scrolling, or
/// the whole list moving, moves nothing.
///
/// With Reduce Motion on nothing slides: it is at its new place at once
/// and fades in there over `durationFast`, the fast crossfade.
class MovesAlong extends StatefulWidget {
  const MovesAlong({super.key, required this.child});

  final Widget child;

  @override
  State<MovesAlong> createState() => _MovesAlongState();
}

class _MovesAlongState extends State<MovesAlong>
    with SingleTickerProviderStateMixin {
  late final AnimationController _run = AnimationController(
    vsync: this,
    animationBehavior: ReduceMotion.behavior,
    duration: AppDurations.durationBase,
    value: 1,
  );

  /// The place moved: slide from it, or with Reduce Motion fade in.
  void _moved() {
    if (!mounted) return;
    final plan = ReduceMotion.plan(
      context,
      duration: AppDurations.durationBase,
      curve: AppEasing.easeSettle,
    );
    _run
      ..duration = plan.duration
      ..forward(from: 0);
  }

  @override
  void dispose() {
    _run.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => _MovesAlongBox(
    run: _run,
    still: ReduceMotion.isOn(context),
    onMoved: _moved,
    child: widget.child,
  );
}

class _MovesAlongBox extends SingleChildRenderObjectWidget {
  const _MovesAlongBox({
    required this.run,
    required this.still,
    required this.onMoved,
    required super.child,
  });

  final Animation<double> run;
  final bool still;
  final VoidCallback onMoved;

  @override
  _RenderMovesAlong createRenderObject(BuildContext context) =>
      _RenderMovesAlong(run: run, still: still, onMoved: onMoved);

  @override
  void updateRenderObject(
    BuildContext context,
    _RenderMovesAlong renderObject,
  ) {
    renderObject
      ..still = still
      ..onMoved = onMoved;
  }
}

/// Paints its child between the place its parent gave it last and the one
/// it has now, by how far [run] has come.
class _RenderMovesAlong extends RenderProxyBox {
  _RenderMovesAlong({
    required this.run,
    required bool still,
    required this.onMoved,
  }) : _still = still;

  final Animation<double> run;
  VoidCallback onMoved;

  /// Whether it fades in at its new place rather than sliding there.
  bool get still => _still;
  bool _still;
  set still(bool value) {
    if (value == _still) return;
    _still = value;
    markNeedsCompositingBitsUpdate();
    markNeedsPaint();
  }

  /// The fade is a layer of its own.
  @override
  bool get alwaysNeedsCompositing => _still;

  /// Where the parent placed it at the last paint, and how far that was
  /// from where it is now, when a move runs.
  Offset? _placed;
  Offset _from = Offset.zero;

  @override
  void attach(PipelineOwner owner) {
    super.attach(owner);
    run.addListener(markNeedsPaint);
  }

  @override
  void detach() {
    run.removeListener(markNeedsPaint);
    super.detach();
  }

  Offset? get _place => switch (parentData) {
    final BoxParentData data => data.offset,
    _ => null,
  };

  @override
  void paint(PaintingContext context, Offset offset) {
    final place = _place;
    final was = _placed;
    _placed = place;
    if (place != null && was != null && place != was) {
      // From where it shows now, so a move during a move carries on.
      _from = was - place + _from * (1 - _settled);
      // After this frame: nothing may be started while it paints.
      WidgetsBinding.instance.addPostFrameCallback((_) => onMoved());
      _paintAt(context, offset, shown: 0);
      return;
    }
    _paintAt(context, offset, shown: run.value);
  }

  double get _settled => AppEasing.easeSettle.transform(run.value);

  void _paintAt(
    PaintingContext context,
    Offset offset, {
    required double shown,
  }) {
    if (shown >= 1 || _from == Offset.zero) {
      if (shown >= 1) _from = Offset.zero;
      super.paint(context, offset);
      return;
    }
    if (still) {
      context.pushOpacity(
        offset,
        Color.getAlphaFromOpacity(MotionPlan.fade.curve.transform(shown)),
        super.paint,
      );
      return;
    }
    final settled = AppEasing.easeSettle.transform(shown);
    super.paint(context, offset + _from * (1 - settled));
  }
}
