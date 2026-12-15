import 'package:material_ui/material_ui.dart';

import '../../core/theme/theme.dart';
import '../../core/widgets/widgets.dart';
import '../../l10n/generated/app_localizations.dart';

/// The split offer on the host's Home (V2CostOffer): a `surface` hero card
/// (`radius-lg`, `space-4` inside, `space-3` between its rows). The coin in
/// `coral-ink` on a `coral-tint` `date-tile-lg` square with `radius-md`
/// corners, beside [eyebrow] ("Friendsgiving · last night") in `overline`,
/// capitals and `text-muted` over "Split the cost?" in `title-2`; then "8
/// people came. Add what you spent and it's split evenly among them." in
/// `callout` and `text-muted`; then Split it and Not this time, medium
/// buttons sharing the width `space-2` apart, each pressing down as every
/// button does (Motion 11 tile 4).
///
/// [cameCount] is everyone who came, the host included. While it arrives
/// the coin's square pops in on [pop] (`SplitOfferPop`), as a badge does
/// (Motion 13 tile 6); the words only fade with the card.
class SplitOfferCard extends StatelessWidget {
  const SplitOfferCard({
    super.key,
    required this.eyebrow,
    required this.cameCount,
    required this.onSplit,
    required this.onNotThisTime,
  });

  final String eyebrow;
  final int cameCount;
  final VoidCallback? onSplit;
  final VoidCallback? onNotThisTime;

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    final strings = AppLocalizations.of(context);
    return AppCard(
      kind: AppCardKind.hero,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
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
                    Text(
                      eyebrow.toUpperCase(),
                      style: AppTextStyles.overline.copyWith(
                        color: c.textMuted,
                      ),
                    ),
                    Semantics(
                      header: true,
                      child: WidestWordFits(
                        child: Text(
                          strings.splitOfferTitle,
                          style: AppTextStyles.title2.copyWith(color: c.text),
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
          Text(
            strings.splitOfferMessage(cameCount),
            style: AppTextStyles.callout.copyWith(color: c.textMuted),
          ),
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            spacing: AppSpacing.space2,
            children: [
              Expanded(
                child: AppButton(
                  label: strings.splitOfferSplit,
                  size: AppButtonSize.medium,
                  onPressed: onSplit,
                ),
              ),
              Expanded(
                child: AppButton(
                  label: strings.splitOfferNotThisTime,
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

/// Hands the card's arrival down to its coin, which scales with it while
/// it comes in (Motion 13 tile 6). Going, nothing scales: the card fades.
class SplitOfferPop extends InheritedWidget {
  const SplitOfferPop({super.key, required this.scale, required super.child});

  final Animation<double> scale;

  static Animation<double>? of(BuildContext context) =>
      context.dependOnInheritedWidgetOfExactType<SplitOfferPop>()?.scale;

  @override
  bool updateShouldNotify(SplitOfferPop oldWidget) =>
      scale != oldWidget.scale;
}

/// The coin on its `coral-tint` square. It holds no words, so it may grow.
class _Coin extends StatelessWidget {
  const _Coin();

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    final coin = ExcludeSemantics(
      child: SizedBox(
        width: AppSizes.dateTileLg,
        height: AppSizes.dateTileLg,
        child: DecoratedBox(
          decoration: BoxDecoration(
            color: c.coralTint,
            borderRadius: BorderRadius.circular(AppRadii.radiusMd),
          ),
          child: Center(
            child: AppIcon(
              AppIcons.money,
              size: SplitAmounts.offerIcon,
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
