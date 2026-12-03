import 'dart:math' as math;

import 'package:material_ui/material_ui.dart';

import '../../../l10n/generated/app_localizations.dart';
import '../../theme/theme.dart';
import '../icons/app_icon.dart';
import '../icons/app_icons.dart';
import '../layout/tap_slop.dart';
import '../motion/kept_animations.dart';
import '../motion/kept_tween.dart';
import '../motion/pressable.dart';
import '../motion/reduce_motion.dart';

/// Where a [NudgeButton] stands.
enum NudgeButtonState {
  /// "Nudge", ready for a tap.
  ready,

  /// Tapped, and the nudge is on its way: it can't be tapped again.
  sending,

  /// "Nudged", quiet and disabled, until a day has passed.
  nudged,
}

/// The small Nudge pill on a row (MvpGuests, MvpSantaHost) and its motion,
/// Motion 12 · Nudge: a tap sends a coral paper plane off up and to the
/// end on Glide, and once the nudge lands the button settles into a quiet
/// "Nudged" with a check.
///
/// "Nudge" is a small secondary button: `fill` with `text` in `label`,
/// `button-sm` tall, `space-4` sides, a pill. "Nudged" keeps the `fill`
/// ground with a check and its word in `text-subtle`, the disabled look
/// MvpOwedNudged draws for "Nudged today", and can't be tapped. Both faces
/// are always laid out, so the button never changes width, unless
/// [keepsWidth] is false: then it is the width of "Nudge" as the boards
/// draw it at rest, and grows to "Nudged" as it settles, over the same
/// `durationFast` (at once with Reduce Motion on). A row whose words are a
/// sentence (MvpPollHost's "Alex hasn't answered") keeps its words on one
/// line at rest that way.
///
/// The board flies the plane in 650 ms; the nearest token is
/// `durationSlow`. It flies over everything around it, so the row's group
/// doesn't clip it. The check pops on `easePop` and the words fade in, in
/// `durationFast`; they never change size. With Reduce Motion on no plane
/// flies, and the two faces only crossfade.
///
/// A null [onPressed] shows "Nudge" disabled, as while offline.
///
/// A Nudge in a list of balances ([opens]: MvpMoney, MvpHome and
/// MvpExpenseMine link it to MvpOwed) doesn't send: a tap opens Owed to
/// you, where the wide Nudge sends and Mark as paid is. No plane flies, and
/// "Nudged" keeps its quiet look but can still be tapped.
class NudgeButton extends StatefulWidget {
  const NudgeButton({
    super.key,
    required this.state,
    required this.onPressed,
    this.semanticLabel,
    this.nudgedSemanticLabel,
    this.keepsWidth = true,
    this.opens = false,
  });

  final NudgeButtonState state;
  final VoidCallback? onPressed;

  /// What a screen reader hears while it can be sent, such as "Nudge
  /// Alex". Defaults to "Nudge".
  final String? semanticLabel;

  /// What a screen reader hears once it is sent, such as "You nudged
  /// Alex". Defaults to "Nudged".
  final String? nudgedSemanticLabel;

  /// Whether it holds the width of "Nudged" while it reads "Nudge", so it
  /// never changes width (the default), or is only as wide as its face.
  final bool keepsWidth;

  /// Whether a tap opens the screen the nudge is sent from, rather than
  /// send it: no plane, and tappable while it reads "Nudged".
  final bool opens;

  @override
  State<NudgeButton> createState() => _NudgeButtonState();
}

class _NudgeButtonState extends State<NudgeButton>
    with SingleTickerProviderStateMixin {
  late final AnimationController _flight = AnimationController(
    vsync: this,
    duration: AppDurations.durationSlow,
    animationBehavior: ReduceMotion.behavior,
  )..addStatusListener(_landed);
  late final CurvedAnimation _glide = CurvedAnimation(
    parent: _flight,
    curve: AppEasing.easeGlide,
  );
  final _portal = OverlayPortalController();
  final _link = LayerLink();

  @override
  void dispose() {
    _glide.dispose();
    _flight.dispose();
    super.dispose();
  }

  void _landed(AnimationStatus status) {
    if (status == AnimationStatus.completed && _portal.isShowing) {
      _portal.hide();
    }
  }

  void _tap() {
    widget.onPressed?.call();
    if (widget.opens || ReduceMotion.isOn(context)) return;
    _portal.show();
    _flight.forward(from: 0);
  }

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    final strings = AppLocalizations.of(context);
    final plan = ReduceMotion.plan(
      context,
      duration: AppDurations.durationFast,
      curve: AppEasing.easeSettle,
    );
    final state = widget.state;
    final nudged = state == NudgeButtonState.nudged;
    final live = state == NudgeButtonState.ready && widget.onPressed != null;
    final tappable = widget.onPressed != null && (live || widget.opens);

    final resting = KeptOpacity(
      opacity: nudged ? 0 : 1,
      duration: plan.duration,
      curve: plan.curve,
      child: KeptTween<Color?>(
        tween: ColorTween(end: live ? c.text : c.textSubtle),
        duration: plan.duration,
        curve: plan.curve,
        builder: (context, ink, _) => Text(
          strings.nudgeButton,
          style: AppTextStyles.label.copyWith(color: ink),
        ),
      ),
    );
    final quiet = AppTextStyles.label.copyWith(color: c.textSubtle);
    final done = KeptOpacity(
      opacity: nudged ? 1 : 0,
      duration: plan.duration,
      curve: plan.curve,
      child: Row(
        mainAxisSize: MainAxisSize.min,
        spacing: AppSpacing.space2,
        children: [
          KeptScale(
            scale: nudged || !plan.moves ? 1 : 0,
            duration: plan.duration,
            curve: AppEasing.easePop,
            child: AppIcon(
              AppIcons.check,
              color: c.textSubtle,
              size: AppSizes.iconSm,
            ),
          ),
          Flexible(child: Text(strings.nudgeButtonNudged, style: quiet)),
        ],
      ),
    );

    final pill = Container(
      constraints: const BoxConstraints(minHeight: AppSizes.buttonSm),
      // No padding above and below, as the small button has (`padding: 0
      // space-4`): `button-sm` tall until the label outgrows it.
      padding: const EdgeInsets.symmetric(horizontal: AppSpacing.space4),
      decoration: BoxDecoration(
        color: c.fill,
        borderRadius: BorderRadius.circular(AppRadii.radiusPill),
      ),
      child: Stack(
        alignment: Alignment.center,
        children: [
          resting,
          if (widget.keepsWidth)
            done
          else
            // "Nudged" takes room only as it settles: none while the
            // button reads "Nudge", all of it once nudged. It is clipped
            // to the room it has while it grows, and never scaled.
            KeptTween<double>(
              tween: Tween(end: nudged ? 1 : 0),
              duration: plan.moves ? plan.duration : Duration.zero,
              curve: plan.curve,
              child: done,
              builder: (context, room, face) =>
                  Align(widthFactor: room, child: face),
            ),
        ],
      ),
    );

    // Drawn `button-sm` tall, so the row stays `row-min` as the boards
    // draw it; taps still reach it from a `tap-min` square (`TapSlop`).
    return Semantics(
      liveRegion: nudged,
      child: TapSlop(
        child: Pressable(
          onTap: tappable ? _tap : null,
          semanticLabel: nudged
              ? widget.nudgedSemanticLabel ?? strings.nudgeButtonNudged
              : widget.semanticLabel ?? strings.nudgeButton,
          child: ExcludeSemantics(
            child: CompositedTransformTarget(
              link: _link,
              child: OverlayPortal(
                controller: _portal,
                overlayChildBuilder: _plane,
                child: pill,
              ),
            ),
          ),
        ),
      ),
    );
  }

  /// The paper plane, from the button's middle, over everything.
  Widget _plane(BuildContext context) => Align(
    alignment: AlignmentDirectional.topStart,
    child: CompositedTransformFollower(
      link: _link,
      showWhenUnlinked: false,
      targetAnchor: Alignment.center,
      followerAnchor: Alignment.center,
      child: IgnorePointer(
        child: AnimatedBuilder(
          animation: _glide,
          builder: (context, plane) {
            final t = _glide.value;
            final scale = 1 + (MotionAmounts.nudgePlaneScale - 1) * t;
            final turn = MotionAmounts.nudgePlaneTurnDegrees * math.pi / 180;
            return Opacity(
              opacity: (1 - t).clamp(0, 1),
              child: Transform.translate(
                offset: MotionAmounts.nudgePlaneTravel * t,
                child: Transform.rotate(
                  angle: turn * t,
                  child: Transform.scale(scale: scale, child: plane),
                ),
              ),
            );
          },
          child: AppIcon(AppIcons.plane, color: context.colors.coral),
        ),
      ),
    ),
  );
}
