import 'package:flutter/widgets.dart';

import '../../theme/theme.dart';
import 'dim.dart';
import 'kept_animations.dart';
import 'reduce_motion.dart';

/// The press every tappable thing shares (Motion 11 · Press feedback): down
/// to 0.95 scale and 93% brightness in `durationPress`. On release the scale
/// springs back on `easePop` and the dim fades out. The board springs back
/// in 350 ms and undims in 150 ms; the nearest tokens are `durationBase`
/// and `durationFast`.
///
/// With Reduce Motion on nothing scales: the press is the dim alone, fading
/// in and out in `durationFast`, so it still shows.
/// A null [onTap] turns the press off and marks the control disabled.
class Pressable extends StatefulWidget {
  const Pressable({
    super.key,
    required this.onTap,
    required this.child,
    this.semanticLabel,
    this.isButton = true,
    this.toggled,
    this.selected,
    this.checked,
    this.heard = true,
  });

  final VoidCallback? onTap;
  final Widget child;

  /// What a screen reader says, when the child's own words don't say it.
  final String? semanticLabel;

  /// False for controls that announce another role, such as a switch.
  final bool isButton;

  /// On or off, for a switch.
  final bool? toggled;

  /// Picked or not, for one of a choice's options, which a screen reader
  /// hears as one of a group, the picked one "selected".
  final bool? selected;

  /// Ticked or not, for one of several things that can each be picked,
  /// such as a person tile, which a screen reader hears as a checkbox.
  final bool? checked;

  /// False when what is inside says what a tap does itself, as a Home
  /// card's words do while its choices are their own targets: the press
  /// and the tap stay, and no semantics node is added for them.
  final bool heard;

  @override
  State<Pressable> createState() => _PressableState();
}

class _PressableState extends State<Pressable> {
  bool _down = false;

  void _set(bool down) {
    if (_down != down) setState(() => _down = down);
  }

  @override
  void didUpdateWidget(Pressable oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (widget.onTap == null) _down = false;
  }

  @override
  Widget build(BuildContext context) {
    final enabled = widget.onTap != null;
    final still = ReduceMotion.isOn(context);
    final dim = still
        ? MotionPlan.fade
        : MotionPlan(
            duration: _down
                ? AppDurations.durationPress
                : AppDurations.durationFast,
            curve: AppEasing.easeSettle,
          );
    final pressing = GestureDetector(
      behavior: HitTestBehavior.opaque,
      onTapDown: enabled ? (_) => _set(true) : null,
      onTapUp: enabled ? (_) => _set(false) : null,
      onTapCancel: enabled ? () => _set(false) : null,
      onTap: widget.onTap,
      excludeFromSemantics: !widget.heard,
      child: KeptScale(
        scale: _down && !still ? MotionAmounts.pressScale : 1,
        duration: _down
            ? AppDurations.durationPress
            : AppDurations.durationBase,
        curve: _down ? AppEasing.easeSettle : AppEasing.easePop,
        child: AnimatedDim(
          brightness: _down ? MotionAmounts.pressBrightness : 1,
          duration: dim.duration,
          curve: dim.curve,
          child: widget.child,
        ),
      ),
    );
    if (!widget.heard) return pressing;
    return Semantics(
      container: true,
      button: widget.isButton,
      enabled: enabled,
      toggled: widget.toggled,
      selected: widget.selected,
      checked: widget.checked,
      inMutuallyExclusiveGroup: widget.selected != null ? true : null,
      label: widget.semanticLabel,
      child: pressing,
    );
  }
}
