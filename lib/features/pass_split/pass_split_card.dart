import 'package:material_ui/material_ui.dart';

import '../../core/theme/theme.dart';
import '../../core/widgets/widgets.dart';
import '../../l10n/generated/app_localizations.dart';
import '../split/split_offer_card.dart' show SplitOfferPop;

/// The offer to split what Rounds+ cost: a hero card with the coin on its
/// `coral-tint` square, [title] in `headline`, and Split it and Not this
/// time, medium buttons sharing the width.
///
/// On the thank-you [line] is under the title in `footnote`
/// (V2PlusThanksSplit). On Home a renewal has an [eyebrow] over it, in
/// `overline` capitals, and [message] under both in `callout`
/// (V2PlusRenewAsk). Arriving there, the coin's square pops
/// (`SplitOfferPop`), as the split offers' beside it does.
class PassSplitCard extends StatelessWidget {
  const PassSplitCard({
    super.key,
    this.eyebrow,
    required this.title,
    this.line,
    this.message,
    required this.onSplit,
    required this.onNotThisTime,
  });

  final String? eyebrow;
  final String title;
  final String? line;
  final String? message;
  final VoidCallback onSplit;
  final VoidCallback onNotThisTime;

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    final strings = AppLocalizations.of(context);
    final over = eyebrow;
    final under = line;
    final more = message;
    return AppCard(
      kind: AppCardKind.hero,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        mainAxisSize: MainAxisSize.min,
        spacing: AppSpacing.space3,
        children: [
          Row(
            spacing: AppSpacing.space3,
            children: [
              const _Coin(),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    if (over != null)
                      Text(
                        over.toUpperCase(),
                        semanticsLabel: over,
                        style: AppTextStyles.overline.copyWith(
                          color: c.textMuted,
                        ),
                      ),
                    Semantics(
                      header: true,
                      child: Text(
                        title,
                        style: AppTextStyles.headline.copyWith(color: c.text),
                      ),
                    ),
                    if (under != null)
                      Text(
                        under,
                        style: AppTextStyles.footnote.copyWith(
                          color: c.textMuted,
                        ),
                      ),
                  ],
                ),
              ),
            ],
          ),
          if (more != null)
            Text(
              more,
              style: AppTextStyles.callout.copyWith(color: c.textMuted),
            ),
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            spacing: AppSpacing.space2,
            children: [
              Expanded(
                child: AppButton(
                  label: strings.passSplitIt,
                  size: AppButtonSize.medium,
                  onPressed: onSplit,
                ),
              ),
              Expanded(
                child: AppButton(
                  label: strings.passSplitNotThisTime,
                  size: AppButtonSize.medium,
                  tone: AppButtonTone.secondary,
                  onPressed: onNotThisTime,
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }
}

/// The coin on its `coral-tint` square. It holds no words, so it may grow.
class _Coin extends StatelessWidget {
  const _Coin();

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    final coin = ExcludeSemantics(
      child: SizedBox(
        width: AppSizes.dateTile,
        height: AppSizes.dateTile,
        child: DecoratedBox(
          decoration: BoxDecoration(
            color: c.coralTint,
            borderRadius: BorderRadius.circular(AppRadii.radiusMd),
          ),
          child: Center(
            child: AppIcon(
              AppIcons.money,
              size: PassSplitAmounts.coin,
              color: c.coralInk,
            ),
          ),
        ),
      ),
    );
    final scale = SplitOfferPop.of(context);
    if (scale == null) return coin;
    return AnimatedBuilder(
      animation: scale,
      child: coin,
      builder: (context, child) => Transform.scale(
        // Going, it stays whole while the card fades.
        scale: scale.status == AnimationStatus.reverse ? 1 : scale.value,
        child: child,
      ),
    );
  }
}
