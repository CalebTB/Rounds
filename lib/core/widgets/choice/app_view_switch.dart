import 'dart:async';

import 'package:flutter/semantics.dart' show SemanticsRole;
import 'package:flutter/services.dart';
import 'package:material_ui/material_ui.dart';

import '../../theme/theme.dart';
import '../motion/kept_tween.dart';
import '../motion/reduce_motion.dart';
import 'app_choice.dart';
import 'choice_segment.dart';
import 'choice_track.dart';

/// A switch between two to four views or units, where exactly one is
/// always picked (SegmentedControl README, View switch): Repeats' Days,
/// Weeks, Months (MvpCreateRepeatsCustom), and the Events tab's Upcoming
/// and Past.
///
/// A `fill` track with `radius-sm`, holding its options in equal widths;
/// the picked one sits on a `raised` thumb with `radius-xs` and
/// `shadow-control`. Words in `callout-strong`, `text` when picked and
/// `text-muted` otherwise. Once a label stops fitting its share at a large
/// text size, the options stack as rows instead of the text shrinking
/// (`ChoiceTrack`).
///
/// The thumb slides on `easePop` in `durationFast` (Motion 19, the unit
/// switch; KitControls); the option pressed squeezes, and each pick gives
/// a light haptic. With Reduce Motion on the thumb crossfades from one
/// option to the other instead.
///
/// The caller owns the pick: a tap on another option calls [onPicked], and
/// it shows what is passed back as [picked]. A screen reader hears a radio
/// group named [semanticLabel], with one button per option.
class AppViewSwitch<T> extends StatelessWidget {
  const AppViewSwitch({
    super.key,
    required this.options,
    required this.picked,
    required this.onPicked,
    required this.semanticLabel,
  });

  final List<AppChoiceOption<T>> options;
  final T picked;
  final ValueChanged<T> onPicked;
  final String semanticLabel;

  void _pick(T value) {
    if (value == picked) return;
    unawaited(HapticFeedback.lightImpact());
    onPicked(value);
  }

  @override
  Widget build(BuildContext context) {
    assert(
      options.length >= 2 && options.length <= 4,
      'a switch offers two to four options',
    );
    final c = context.colors;
    final crossfade = ReduceMotion.isOn(context);
    final at = options
        .indexWhere((option) => option.value == picked)
        .clamp(0, options.length - 1)
        .toDouble();
    final segments = [
      for (final option in options)
        ChoiceSegment(
          label: option.label,
          picked: option.value == picked,
          fills: crossfade,
          pickedInk: c.text,
          restingInk: c.textMuted,
          fill: c.raised,
          fillRadius: AppRadii.radiusXs,
          minHeight: ComponentAmounts.viewSwitchSegmentMin,
          onTap: () => _pick(option.value),
        ),
    ];
    return Semantics(
      container: true,
      explicitChildNodes: true,
      role: SemanticsRole.radioGroup,
      label: semanticLabel,
      child: DecoratedBox(
        decoration: BoxDecoration(
          color: c.fill,
          borderRadius: BorderRadius.circular(AppRadii.radiusSm),
        ),
        child: KeptTween<double>(
          tween: Tween(end: at),
          duration: AppDurations.durationFast,
          curve: AppEasing.easePop,
          builder: (context, thumbAt, _) => ChoiceTrack(
            pillAt: thumbAt,
            // With Reduce Motion on each option fades its own thumb.
            pillOpacity: crossfade ? 0 : 1,
            pillScale: 1,
            pillColor: c.raised,
            pillRadius: AppRadii.radiusXs,
            pillShadows: context.shadows.shadowControl,
            padding: ComponentAmounts.viewSwitchInset,
            gap: 0,
            options: segments,
          ),
        ),
      ),
    );
  }
}
