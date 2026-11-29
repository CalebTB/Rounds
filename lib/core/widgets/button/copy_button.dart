import 'dart:async';

import 'package:flutter/services.dart';
import 'package:material_ui/material_ui.dart';

import '../../../l10n/generated/app_localizations.dart';
import '../../theme/theme.dart';
import '../icons/app_icon.dart';
import '../icons/app_icons.dart';
import '../motion/kept_animations.dart';
import '../motion/kept_tween.dart';
import '../motion/pressable.dart';
import '../motion/reduce_motion.dart';

/// The small Copy pill (MvpCrewInvite) and its motion, Motion 12 · Copy
/// invite link: a tap copies [text] with the phone's own clipboard and a
/// light haptic (decision 11), the button goes `mint-tint` with a
/// `mint-ink` check and "Copied", then quietly turns back after
/// `CopyTiming.copiedFor`.
///
/// The board pops the check and raises "Copied" in 300 ms; the nearest
/// token is `durationFast`, on `easePop` for the check and `easeSettle` for
/// the words, which rise whole and never change size. The ground changes
/// in `durationFast`. With Reduce Motion on the two faces only crossfade.
/// Both faces are always laid out, so the button never changes width.
class CopyButton extends StatefulWidget {
  const CopyButton({super.key, required this.text, this.semanticLabel});

  /// What lands on the clipboard.
  final String text;

  /// What a screen reader hears at rest, such as "Copy the code". Defaults
  /// to "Copy".
  final String? semanticLabel;

  @override
  State<CopyButton> createState() => _CopyButtonState();
}

class _CopyButtonState extends State<CopyButton> {
  bool _copied = false;
  Timer? _reset;

  @override
  void dispose() {
    _reset?.cancel();
    super.dispose();
  }

  Future<void> _copy() async {
    await Clipboard.setData(ClipboardData(text: widget.text));
    unawaited(HapticFeedback.lightImpact());
    if (!mounted) return;
    setState(() => _copied = true);
    _reset?.cancel();
    _reset = Timer(CopyTiming.copiedFor, () {
      if (mounted) setState(() => _copied = false);
    });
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
    final ink = _copied ? c.mintInk : c.text;
    final style = AppTextStyles.label.copyWith(color: ink);

    final resting = KeptOpacity(
      opacity: _copied ? 0 : 1,
      duration: plan.duration,
      curve: plan.curve,
      child: Text(strings.copyButtonCopy, style: style),
    );
    final copied = KeptOpacity(
      opacity: _copied ? 1 : 0,
      duration: plan.duration,
      curve: plan.curve,
      child: Row(
        mainAxisSize: MainAxisSize.min,
        spacing: AppSpacing.space2,
        children: [
          KeptScale(
            scale: _copied || !plan.moves ? 1 : 0,
            duration: plan.duration,
            curve: AppEasing.easePop,
            child: AppIcon(AppIcons.check, color: ink, size: AppSizes.iconSm),
          ),
          Flexible(
            child: KeptTween<double>(
              tween: Tween(end: _copied || !plan.moves ? 0 : 1),
              duration: plan.duration,
              curve: plan.curve,
              builder: (context, below, child) => Transform.translate(
                offset: Offset(0, MotionAmounts.copiedRise * below),
                child: child,
              ),
              child: Text(strings.copyButtonCopied, style: style),
            ),
          ),
        ],
      ),
    );

    final pill = KeptTween<Color?>(
      tween: ColorTween(end: _copied ? c.mintTint : c.fill),
      duration: plan.duration,
      curve: plan.curve,
      child: Stack(alignment: Alignment.center, children: [resting, copied]),
      builder: (context, ground, faces) => Container(
        constraints: const BoxConstraints(minHeight: AppSizes.buttonSm),
        // No padding above and below, as the board's Copy and the small
        // button have (`padding: 0 space-4`): `button-sm` tall until the
        // label outgrows it.
        padding: const EdgeInsets.symmetric(horizontal: AppSpacing.space4),
        decoration: BoxDecoration(
          color: ground,
          borderRadius: BorderRadius.circular(AppRadii.radiusPill),
        ),
        child: faces,
      ),
    );

    return Semantics(
      liveRegion: _copied,
      child: Pressable(
        onTap: _copy,
        semanticLabel: _copied
            ? strings.copyButtonCopied
            : widget.semanticLabel ?? strings.copyButtonCopy,
        child: ExcludeSemantics(
          child: ConstrainedBox(
            constraints: const BoxConstraints(
              minWidth: AppSizes.tapMin,
              minHeight: AppSizes.tapMin,
            ),
            child: Center(widthFactor: 1, heightFactor: 1, child: pill),
          ),
        ),
      ),
    );
  }
}
