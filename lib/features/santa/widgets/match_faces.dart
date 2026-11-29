import 'package:flutter/rendering.dart' show OverflowBoxFit;
import 'package:material_ui/material_ui.dart';

import '../../../core/theme/theme.dart';
import '../../../core/widgets/widgets.dart';
import '../../../l10n/generated/app_localizations.dart';

/// The `plum` ground of a face of the match card, `radius-lg` corners
/// (MvpSantaMatch and MvpSantaRevealed), with its words centred and
/// [padding] round them. It fills the height the card gives it and
/// centres the words in it; while the card is shorter than the words, as
/// it is for the face turned away mid-flip, they are cut off at its edge
/// rather than spilling out.
class MatchGround extends StatelessWidget {
  const MatchGround({super.key, required this.padding, required this.child});

  final EdgeInsets padding;
  final Widget child;

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    return ClipRRect(
      borderRadius: BorderRadius.circular(AppRadii.radiusLg),
      child: ColoredBox(
        color: c.plum,
        child: OverflowBox(
          fit: OverflowBoxFit.deferToChild,
          minHeight: 0,
          maxHeight: double.infinity,
          child: Padding(
            padding: padding,
            child: DefaultTextStyle.merge(
              textAlign: TextAlign.center,
              child: child,
            ),
          ),
        ),
      ),
    );
  }
}

/// The face of your match card while it is hidden (MvpSantaMatch): YOUR
/// MATCH, four dots where the name will be, "Tap to reveal" and "Only you
/// can see this.", `space-2` apart, `space-6` above and below. The whole
/// face is [onTap]'s target. [dotsIn] says how far each dot has risen into
/// place, from 0 to 1, as they land after names are drawn (Motion 24).
class MatchHiddenFace extends StatelessWidget {
  const MatchHiddenFace({super.key, required this.dotsIn, required this.onTap});

  /// One for each of the four dots.
  final List<double> dotsIn;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    final strings = AppLocalizations.of(context);
    return Pressable(
      onTap: onTap,
      child: MatchGround(
        padding: const EdgeInsets.symmetric(
          horizontal: AppSpacing.space4,
          vertical: AppSpacing.space6,
        ),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          spacing: AppSpacing.space2,
          children: [
            Text(
              strings.santaMatchEyebrow.toUpperCase(),
              style: AppTextStyles.overline.copyWith(color: c.onPlumMuted),
            ),
            ExcludeSemantics(
              child: Row(
                mainAxisSize: MainAxisSize.min,
                spacing: AppSpacing.space2,
                children: [
                  for (final rise in dotsIn)
                    Opacity(
                      opacity: rise.clamp(0.0, 1.0),
                      child: Transform.translate(
                        offset: Offset(0, AppSpacing.space2 * (1 - rise)),
                        child: Text(
                          strings.santaMatchDot,
                          style: AppTextStyles.title1.copyWith(color: c.onPlum),
                        ),
                      ),
                    ),
                ],
              ),
            ),
            Text(
              strings.santaMatchTapToReveal,
              style: AppTextStyles.headline.copyWith(color: c.onPlum),
            ),
            Text(
              strings.santaMatchOnlyYou,
              style: AppTextStyles.footnote.copyWith(color: c.onPlumMuted),
            ),
          ],
        ),
      ),
    );
  }
}

/// The face of your match card once it shows (MvpSantaRevealed): the
/// [content], your match, then `space-2` below it the small Hide button,
/// `surface` with `text`, that calls [onHide]. `space-5` above and below.
class MatchRevealedFace extends StatelessWidget {
  const MatchRevealedFace({
    super.key,
    required this.content,
    required this.onHide,
  });

  final Widget content;
  final VoidCallback? onHide;

  @override
  Widget build(BuildContext context) {
    return MatchGround(
      padding: const EdgeInsets.symmetric(
        horizontal: AppSpacing.space4,
        vertical: AppSpacing.space5,
      ),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        spacing: AppSpacing.space2,
        children: [
          content,
          AppButton(
            label: AppLocalizations.of(context).santaMatchHide,
            onPressed: onHide,
            size: AppButtonSize.small,
            tone: AppButtonTone.surface,
          ),
        ],
      ),
    );
  }
}
