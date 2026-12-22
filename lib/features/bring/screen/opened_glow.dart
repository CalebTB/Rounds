import 'dart:async';

import 'package:material_ui/material_ui.dart';

import '../../../core/theme/theme.dart';
import '../../../core/widgets/widgets.dart';

/// What a grey line in a chat named, glowing once on the page it opened
/// (Motion 52 · A grey line opens its page over the chat): a bring list's
/// row or a cost's summary. When [glows], [child], or the box [target]
/// keys inside it, scrolls into view if it is off screen as the page slides in,
/// and once the page has settled (`durationBase`) it glows with Motion
/// 41's glow: a `lavender` ring grows round it to
/// `ChatReplyAmounts.glowSpread` a quarter of the way through
/// `durationSlow` twice, then shrinks away.
///
/// The ring is drawn here, behind [child], rather than by the target, so a
/// row that clips itself as it lands (`BringLandingRows`) doesn't clip it.
///
/// With Reduce Motion on the target comes into view at once and there is
/// no glow.
class OpenedGlow extends StatefulWidget {
  const OpenedGlow({
    super.key,
    this.target,
    required this.glows,
    required this.radius,
    required this.child,
  });

  /// The key of the box inside [child] that glows; null for [child] itself.
  final GlobalKey? target;

  /// Whether the page was opened from a line, read once as it opens.
  final bool glows;

  /// The target's corners.
  final double radius;
  final Widget child;

  @override
  State<OpenedGlow> createState() => _OpenedGlowState();
}

class _OpenedGlowState extends State<OpenedGlow>
    with SingleTickerProviderStateMixin {
  late final AnimationController _glow = AnimationController(
    vsync: this,
    duration: AppDurations.durationSlow * 2,
    animationBehavior: ReduceMotion.behavior,
  );

  late final Animation<double> _strength = TweenSequence<double>([
    TweenSequenceItem(
      tween: Tween(begin: 0, end: 1),
      weight: ChatReplyAmounts.glowPeakAt,
    ),
    TweenSequenceItem(
      tween: Tween(begin: 1, end: 0),
      weight: 1 - ChatReplyAmounts.glowPeakAt,
    ),
  ]).animate(_glow);

  Timer? _wait;

  @override
  void initState() {
    super.initState();
    if (widget.glows) {
      WidgetsBinding.instance.addPostFrameCallback((_) => _show());
    }
  }

  @override
  void dispose() {
    _wait?.cancel();
    _glow.dispose();
    super.dispose();
  }

  void _show() {
    if (!mounted) return;
    final box = _targetBox;
    if (box == null) return;
    final still = ReduceMotion.isOn(context);
    // With room for the ring round it.
    box.showOnScreen(
      rect: (Offset.zero & box.size).inflate(ChatReplyAmounts.glowSpread),
      duration: still ? Duration.zero : AppDurations.durationBase,
      curve: AppEasing.easeGlide,
    );
    if (still) return;
    _wait = Timer(AppDurations.durationBase, () => unawaited(_glow.forward()));
  }

  RenderBox? get _targetBox =>
      (widget.target == null ? context : widget.target!.currentContext)
              ?.findRenderObject()
          as RenderBox?;

  /// Where the target is inside this widget; null once it has gone.
  Rect? _targetRect() {
    final box = _targetBox;
    if (box == null || !box.hasSize) return null;
    final here = context.findRenderObject();
    return MatrixUtils.transformRect(
      box.getTransformTo(here),
      Offset.zero & box.size,
    );
  }

  @override
  Widget build(BuildContext context) => CustomPaint(
    painter: _Ring(
      strength: _strength,
      rect: _targetRect,
      radius: Radius.circular(widget.radius),
      color: context.colors.lavender,
    ),
    child: widget.child,
  );
}

/// The ring round [rect], as wide as [strength] makes it. Only the ring:
/// what it goes round may have no ground of its own.
class _Ring extends CustomPainter {
  _Ring({
    required this.strength,
    required this.rect,
    required this.radius,
    required this.color,
  }) : super(repaint: strength);

  final Animation<double> strength;
  final Rect? Function() rect;
  final Radius radius;
  final Color color;

  @override
  void paint(Canvas canvas, Size size) {
    if (strength.value <= 0) return;
    final around = rect();
    if (around == null) return;
    final inner = RRect.fromRectAndRadius(around, radius);
    canvas.drawDRRect(
      inner.inflate(ChatReplyAmounts.glowSpread * strength.value),
      inner,
      Paint()..color = color,
    );
  }

  @override
  bool shouldRepaint(_Ring oldDelegate) =>
      oldDelegate.color != color || oldDelegate.radius != radius;
}
