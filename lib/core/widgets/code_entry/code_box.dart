import 'dart:async';

import 'package:material_ui/material_ui.dart';

import '../../theme/theme.dart';
import '../motion/kept_tween.dart';
import '../motion/reduce_motion.dart';
import 'code_caret.dart';

/// The colours of one code box: its ground, its 2px ring and its digit.
@immutable
class CodeBoxLook {
  const CodeBoxLook({
    required this.ground,
    required this.ring,
    required this.ink,
  });

  final Color ground;
  final Color ring;
  final Color ink;

  static CodeBoxLook lerp(CodeBoxLook a, CodeBoxLook b, double t) =>
      CodeBoxLook(
        ground: Color.lerp(a.ground, b.ground, t)!,
        ring: Color.lerp(a.ring, b.ring, t)!,
        ink: Color.lerp(a.ink, b.ink, t)!,
      );

  @override
  bool operator ==(Object other) =>
      other is CodeBoxLook &&
      other.ground == ground &&
      other.ring == ring &&
      other.ink == ink;

  @override
  int get hashCode => Object.hash(ground, ring, ink);
}

class _LookTween extends Tween<CodeBoxLook> {
  _LookTween({required CodeBoxLook end}) : super(end: end);

  @override
  CodeBoxLook lerp(double t) => CodeBoxLook.lerp(begin!, end!, t);
}

/// One box of the code (MvpCode, Motion 4 · Code entry): `surface`,
/// `radius-sm`, at least `row-min` tall, with the 2px ring inside it and
/// its digit in `title-2`, centred.
///
/// Its colours change in `durationFast` on `easeSettle`, after [lookAfter]
/// (the right code's `duration-stagger` wave). A digit arriving in an empty
/// box rises `space-2` into place as it fades in, in `durationFast` on
/// `easeSettle`; a digit taken away goes at once. With Reduce Motion on the
/// digit only fades in. Text never changes size.
///
/// Every box lays out a [held] digit it doesn't draw, so empty and filled
/// boxes are the same height and the [caret] is as tall as a digit's line.
/// Where the room is narrower than a digit, as at the largest text sizes on
/// a small phone, the box's content is drawn smaller to fit, by layout,
/// never by a motion.
class CodeBox extends StatefulWidget {
  const CodeBox({
    super.key,
    required this.digit,
    required this.held,
    required this.look,
    required this.caret,
    this.lookAfter = Duration.zero,
  });

  /// The digit typed in this box, or empty.
  final String digit;

  /// The widest digit, laid out but not drawn, to hold the box's size.
  final String held;
  final CodeBoxLook look;

  /// Whether the caret blinks here: the next digit's box, while typing.
  final bool caret;

  /// How long the box waits before it eases to a new [look].
  final Duration lookAfter;

  @override
  State<CodeBox> createState() => _CodeBoxState();
}

class _CodeBoxState extends State<CodeBox> with SingleTickerProviderStateMixin {
  late final AnimationController _land = AnimationController(
    vsync: this,
    animationBehavior: ReduceMotion.behavior,
    duration: AppDurations.durationFast,
    value: 1,
  );
  late CodeBoxLook _look = widget.look;
  Timer? _wait;
  bool _fades = false;

  @override
  void didUpdateWidget(CodeBox oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.digit.isEmpty && widget.digit.isNotEmpty) {
      _fades = ReduceMotion.isOn(context);
      _land.forward(from: 0);
    }
    if (widget.look != oldWidget.look) {
      _wait?.cancel();
      if (widget.lookAfter == Duration.zero) {
        _look = widget.look;
      } else {
        _wait = Timer(widget.lookAfter, () {
          if (mounted) setState(() => _look = widget.look);
        });
      }
    }
  }

  @override
  void dispose() {
    _wait?.cancel();
    _land.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final radius = BorderRadius.circular(AppRadii.radiusSm);
    return KeptTween<CodeBoxLook>(
      tween: _LookTween(end: _look),
      duration: AppDurations.durationFast,
      curve: AppEasing.easeSettle,
      builder: (context, look, _) => Container(
        constraints: const BoxConstraints(minHeight: AppSizes.rowMin),
        alignment: Alignment.center,
        // The digit keeps clear of the ring inside the box.
        padding: const EdgeInsets.symmetric(horizontal: Hairlines.ring),
        decoration: BoxDecoration(color: look.ground, borderRadius: radius),
        foregroundDecoration: BoxDecoration(
          borderRadius: radius,
          border: Border.all(color: look.ring, width: Hairlines.ring),
        ),
        child: FittedBox(
          fit: BoxFit.scaleDown,
          child: Stack(
            alignment: Alignment.center,
            children: [
              Visibility(
                visible: false,
                maintainSize: true,
                maintainAnimation: true,
                maintainState: true,
                child: Text(widget.held, style: AppTextStyles.title2),
              ),
              if (widget.digit.isNotEmpty) _landing(look.ink),
              if (widget.caret)
                const Positioned(top: 0, bottom: 0, child: CodeCaret()),
            ],
          ),
        ),
      ),
    );
  }

  Widget _landing(Color ink) => AnimatedBuilder(
    animation: _land,
    child: Text(widget.digit, style: AppTextStyles.title2.copyWith(color: ink)),
    builder: (context, digit) {
      final curve = _fades ? MotionPlan.fade.curve : AppEasing.easeSettle;
      final t = curve.transform(_land.value);
      return Opacity(
        opacity: t.clamp(0.0, 1.0),
        child: Transform.translate(
          offset: Offset(0, _fades ? 0 : AppSpacing.space2 * (1 - t)),
          child: digit,
        ),
      );
    },
  );
}
