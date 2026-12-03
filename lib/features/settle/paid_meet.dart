import 'dart:async';

import 'package:flutter/services.dart';
import 'package:material_ui/material_ui.dart';

import '../../l10n/generated/app_localizations.dart';
import '../../core/theme/theme.dart';
import '../../core/widgets/widgets.dart';

/// The brand moment of a settled debt (Motion 6 · Mark as paid): a plum
/// circle and a coral one, each `avatar-lg`, slide together from
/// `avatar-lg` either side on `easeGlide` over `durationSlow`, in from
/// clear and fading as they meet; the mint tick pops where they meet on
/// `easePop` in `durationFast`, ending as the glide does, with the
/// success haptic. It plays here and nowhere else in the app.
///
/// With [play] false, or Reduce Motion on, the tick is in place from the
/// start and nothing moves; the Paid state comes in on the fast crossfade
/// around it. The haptic still lands as it shows when it plays.
class PaidMeet extends StatefulWidget {
  const PaidMeet({super.key, this.play = true});

  final bool play;

  @override
  State<PaidMeet> createState() => _PaidMeetState();
}

class _PaidMeetState extends State<PaidMeet>
    with SingleTickerProviderStateMixin {
  late final AnimationController _meet = AnimationController(
    vsync: this,
    duration: AppDurations.durationSlow,
    animationBehavior: ReduceMotion.behavior,
  );

  /// Where the circles are: from `avatar-lg` apart to met.
  late final Animation<double> _glide = _meet.drive(
    CurveTween(
      curve: const Interval(
        0,
        MotionAmounts.paidCirclesMeetAt,
        curve: AppEasing.easeGlide,
      ),
    ),
  );

  late final Animation<double> _shown = _meet.drive(
    TweenSequence([
      TweenSequenceItem(
        tween: Tween(
          begin: 0.0,
          end: 1.0,
        ).chain(CurveTween(curve: AppEasing.easeGlide)),
        weight: MotionAmounts.paidCirclesShownBy,
      ),
      TweenSequenceItem(
        tween: ConstantTween(1.0),
        weight:
            MotionAmounts.paidCirclesMeetAt - MotionAmounts.paidCirclesShownBy,
      ),
      TweenSequenceItem(
        tween: Tween(
          begin: 1.0,
          end: 0.0,
        ).chain(CurveTween(curve: AppEasing.easeGlide)),
        weight: 1 - MotionAmounts.paidCirclesMeetAt,
      ),
    ]),
  );

  /// The tick's pop, over the glide's last `durationFast`.
  late final Animation<double> _pop = _meet.drive(
    CurveTween(
      curve: Interval(
        1 -
            AppDurations.durationFast.inMicroseconds /
                AppDurations.durationSlow.inMicroseconds,
        1,
        curve: AppEasing.easePop,
      ),
    ),
  );

  bool _started = false;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (_started) return;
    _started = true;
    if (widget.play && !ReduceMotion.isOn(context)) {
      _meet.addStatusListener(_landed);
      _meet.forward();
    } else {
      _meet.value = 1;
      if (widget.play) unawaited(HapticFeedback.successNotification());
    }
  }

  void _landed(AnimationStatus status) {
    if (status.isCompleted) {
      unawaited(HapticFeedback.successNotification());
    }
  }

  @override
  void dispose() {
    _meet.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    const lg = AppSizes.avatarLg;
    // Heard as one picture, "Done", as Motion 6's board labels it.
    return Semantics(
      image: true,
      label: AppLocalizations.of(context).settlePaidTickLabel,
      child: ExcludeSemantics(
        child: SizedBox(
          width: lg * 3,
          height: lg,
          child: AnimatedBuilder(
            animation: _meet,
            builder: (context, _) {
              final apart = lg * (1 - _glide.value);
              final shown = _meet.isCompleted ? 0.0 : _shown.value;
              return Stack(
                alignment: Alignment.center,
                clipBehavior: Clip.none,
                children: [
                  _circle(c.plum, -apart, shown),
                  _circle(c.coral, apart, shown),
                  Transform.scale(scale: _pop.value, child: _tick(c)),
                ],
              );
            },
          ),
        ),
      ),
    );
  }

  Widget _circle(Color color, double dx, double opacity) => Opacity(
    opacity: opacity.clamp(0, 1),
    child: Transform.translate(
      offset: Offset(dx, 0),
      child: _round(color, null),
    ),
  );

  Widget _tick(AppColors c) => _round(
    c.mint,
    AppIcon(AppIcons.check, color: c.onMint, size: AppSizes.avatarLg / 2),
  );

  static Widget _round(Color color, Widget? child) => SizedBox.fromSize(
    size: const Size.square(AppSizes.avatarLg),
    child: DecoratedBox(
      decoration: BoxDecoration(color: color, shape: BoxShape.circle),
      child: child == null ? null : Center(child: child),
    ),
  );
}
