import 'dart:ui' show lerpDouble;

import 'package:flutter/services.dart';
import 'package:material_ui/material_ui.dart';

import '../../theme/theme.dart';
import '../motion/kept_switcher.dart';
import '../motion/pressable.dart';
import '../motion/reduce_motion.dart';

/// An on/off setting that takes effect the moment it is flipped (Switch
/// README). It sits at the right end of a list row, with the row's title
/// as its [semanticLabel].
///
/// The knob slides on `easePop` and stretches as it goes while the track
/// fades from `fill` to `plum` (Motion 11 · Switch). With Reduce Motion on
/// the two states crossfade. A null [onChanged] shows it at half opacity.
class AppSwitch extends StatefulWidget {
  const AppSwitch({
    super.key,
    required this.value,
    required this.onChanged,
    required this.semanticLabel,
  });

  final bool value;
  final ValueChanged<bool>? onChanged;

  /// The row title: the thing, not the action ("Birthday reminders").
  final String semanticLabel;

  @override
  State<AppSwitch> createState() => _AppSwitchState();
}

class _AppSwitchState extends State<AppSwitch>
    with SingleTickerProviderStateMixin {
  // Motion 11 draws the knob at 300 ms and the track at 250 ms; the nearest
  // token for both is durationFast.
  late final AnimationController _run = AnimationController(
    vsync: this,
    animationBehavior: ReduceMotion.behavior,
    duration: AppDurations.durationFast,
    value: 1,
  );

  /// Where the knob is coming from and going to: 0 off, 1 on. A flip in
  /// the middle of a slide starts from where the knob is.
  late double _from = widget.value ? 1 : 0;
  late double _to = _from;

  static final Animatable<double> _stretch = TweenSequence<double>([
    TweenSequenceItem(
      tween: Tween<double>(
        begin: 1,
        end: MotionAmounts.switchKnobStretch,
      ).chain(CurveTween(curve: AppEasing.easeSettle)),
      weight: MotionAmounts.switchStretchAt,
    ),
    TweenSequenceItem(
      tween: Tween<double>(
        begin: MotionAmounts.switchKnobStretch,
        end: 1,
      ).chain(CurveTween(curve: AppEasing.easeSettle)),
      weight: 1 - MotionAmounts.switchStretchAt,
    ),
  ]);

  double get _position =>
      lerpDouble(_from, _to, AppEasing.easePop.transform(_run.value))!;

  @override
  void didUpdateWidget(AppSwitch oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.value != widget.value) {
      _from = _position.clamp(0.0, 1.0);
      _to = widget.value ? 1 : 0;
      _run.forward(from: 0);
    }
  }

  @override
  void dispose() {
    _run.dispose();
    super.dispose();
  }

  void _flip() {
    HapticFeedback.lightImpact();
    widget.onChanged?.call(!widget.value);
  }

  @override
  Widget build(BuildContext context) {
    final enabled = widget.onChanged != null;
    final Widget face;
    if (ReduceMotion.isOn(context)) {
      final fade = MotionPlan.fade;
      face = KeptSwitcher(
        duration: fade.duration,
        switchInCurve: fade.curve,
        switchOutCurve: fade.curve,
        child: _SwitchFace(
          key: ValueKey(widget.value),
          position: widget.value ? 1 : 0,
          stretch: 1,
        ),
      );
    } else {
      face = AnimatedBuilder(
        animation: _run,
        builder: (context, _) => _SwitchFace(
          position: _position,
          track: lerpDouble(
            _from,
            _to,
            AppEasing.easeSettle.transform(_run.value),
          )!,
          stretch: _from == _to ? 1 : _stretch.transform(_run.value),
        ),
      );
    }
    return Pressable(
      onTap: enabled ? _flip : null,
      isButton: false,
      toggled: widget.value,
      semanticLabel: widget.semanticLabel,
      child: ConstrainedBox(
        constraints: const BoxConstraints(
          minWidth: AppSizes.tapMin,
          minHeight: AppSizes.tapMin,
        ),
        child: Center(
          widthFactor: 1,
          heightFactor: 1,
          child: Opacity(
            opacity: enabled ? 1 : ComponentAmounts.switchDisabledOpacity,
            child: face,
          ),
        ),
      ),
    );
  }
}

/// The track and knob at one moment: [position] 0 is off, 1 is on, and
/// the knob may overshoot a little on `easePop`.
class _SwitchFace extends StatelessWidget {
  const _SwitchFace({
    super.key,
    required this.position,
    required this.stretch,
    double? track,
  }) : track = track ?? position;

  final double position;

  /// How far the track has turned from `fill` to `plum`, 0 to 1.
  final double track;
  final double stretch;

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    const knob = AppSizes.switchHeight - 2 * ComponentAmounts.switchKnobInset;
    return SizedBox(
      width: AppSizes.switchWidth,
      height: AppSizes.switchHeight,
      child: DecoratedBox(
        decoration: BoxDecoration(
          color: Color.lerp(c.fill, c.plum, track),
          borderRadius: BorderRadius.circular(AppRadii.radiusPill),
          // The off track is a neutral control track, so it carries the
          // outline edge; on plum it has none.
          border: Border.all(
            color: Color.lerp(
              c.outline,
              c.outline.withValues(alpha: 0),
              track,
            )!,
          ),
        ),
        child: Padding(
          padding: const EdgeInsets.all(ComponentAmounts.switchKnobInset),
          child: Align(
            alignment: AlignmentDirectional(-1 + 2 * position, 0),
            child: SizedBox(
              width: knob * stretch,
              height: knob,
              child: DecoratedBox(
                decoration: BoxDecoration(
                  color: c.onPlum,
                  borderRadius: BorderRadius.circular(AppRadii.radiusPill),
                  boxShadow: context.shadows.shadowControl,
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}
