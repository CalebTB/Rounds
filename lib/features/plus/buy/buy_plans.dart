import 'package:material_ui/material_ui.dart';

import '../../../core/theme/theme.dart';
import '../../../core/widgets/widgets.dart';
import '../../../l10n/generated/app_localizations.dart';
import '../pass/group_pass.dart';
import 'buy_plan_pair.dart';
import 'buy_state.dart';

/// Yearly and Monthly, side by side, or one over the other where they
/// don't fit (V2PlusBuy, V2PlusBuyLarge): each with its round mark, its
/// name and Apple's price, and on Yearly what it saves.
///
/// Picking the other fades the plum ring across in `duration-fast` and its
/// check pops in (Motion 66). While Rounds+ is being turned on they dim and
/// take no taps (V2PlusBuying). Before Apple has answered, a quiet block
/// stands in each price's place.
class BuyPlans extends StatelessWidget {
  const BuyPlans({super.key, required this.state, required this.onPick});

  final BuyState state;
  final ValueChanged<PassPlan> onPick;

  @override
  Widget build(BuildContext context) {
    final strings = AppLocalizations.of(context);
    final asking = state.prices == BuyPrices.asking;
    final free = state.phase == BuyPhase.selling && !asking;
    return KeptOpacity(
      opacity: state.phase == BuyPhase.paying ? PlusBuyAmounts.plansWorking : 1,
      duration: AppDurations.durationFast,
      curve: AppEasing.easeSettle,
      child: Semantics(
        container: true,
        explicitChildNodes: true,
        label: strings.plusBuyPlans,
        child: BuyPlanPair(
          gap: AppSpacing.space2,
          children: [
            for (final plan in PassPlan.values)
              if (asking || state.productOf(plan) != null)
                _Plan(
                  name: switch (plan) {
                    PassPlan.yearly => strings.plusBuyYearly,
                    PassPlan.monthly => strings.plusBuyMonthly,
                  },
                  price: state.productOf(plan)?.price,
                  every: switch (plan) {
                    PassPlan.yearly => strings.plusBuyAYear,
                    PassPlan.monthly => strings.plusBuyAMonth,
                  },
                  saves: plan == PassPlan.yearly ? state.saves : null,
                  picked: plan == state.plan,
                  onTap: free ? () => onPick(plan) : null,
                ),
          ],
        ),
      ),
    );
  }
}

class _Plan extends StatelessWidget {
  const _Plan({
    required this.name,
    required this.price,
    required this.every,
    required this.saves,
    required this.picked,
    required this.onTap,
  });

  final String name;

  /// Null until Apple has answered.
  final String? price;
  final String every;
  final int? saves;
  final bool picked;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    final corners = BorderRadius.circular(AppRadii.radiusMd);
    final cost = price;
    final head = Row(
      mainAxisSize: MainAxisSize.min,
      spacing: AppSpacing.space2,
      children: [
        _Mark(picked: picked),
        Flexible(
          child: WidestWordFits(
            child: Text(
              name,
              style: AppTextStyles.label.copyWith(color: c.text),
            ),
          ),
        ),
      ],
    );
    return Pressable(
      onTap: onTap,
      selected: picked,
      isButton: false,
      child: DecoratedBox(
        decoration: BoxDecoration(
          color: c.surface,
          borderRadius: corners,
          border: Border.all(color: c.fill),
        ),
        child: Stack(
          children: [
            Padding(
              padding: const EdgeInsets.all(AppSpacing.space3),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                mainAxisSize: MainAxisSize.min,
                spacing: AppSpacing.space1,
                children: [
                  ConstrainedBox(
                    constraints: const BoxConstraints(
                      minHeight: AppSizes.chipSm,
                    ),
                    child: Align(
                      alignment: AlignmentDirectional.centerStart,
                      heightFactor: 1,
                      child: saves == null
                          ? head
                          : TextAndEnd(
                              text: head,
                              end: _Saves(percent: saves!),
                              endMaxShare: null,
                              beside: AppSpacing.space1,
                            ),
                    ),
                  ),
                  if (cost == null)
                    const SkeletonText(
                      style: AppTextStyles.title2,
                      widthFactor: 0.6,
                    )
                  else
                    WidestWordFits(
                      child: Text.rich(
                        TextSpan(
                          text: cost,
                          style: AppTextStyles.title2.copyWith(color: c.text),
                          children: [
                            TextSpan(
                              text: ' $every',
                              style: AppTextStyles.footnote.copyWith(
                                color: c.textMuted,
                              ),
                            ),
                          ],
                        ),
                      ),
                    ),
                ],
              ),
            ),
            Positioned.fill(
              child: IgnorePointer(
                child: KeptOpacity(
                  opacity: picked ? 1 : 0,
                  duration: AppDurations.durationFast,
                  curve: AppEasing.easeSettle,
                  child: DecoratedBox(
                    decoration: BoxDecoration(
                      borderRadius: corners,
                      border: Border.all(color: c.plum, width: Hairlines.ring),
                    ),
                  ),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

/// A plan's round mark: a ring, and once picked a plum circle with a check
/// that pops in.
class _Mark extends StatelessWidget {
  const _Mark({required this.picked});

  final bool picked;

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    final still = ReduceMotion.isOn(context);
    return SizedBox.fromSize(
      size: const Size.square(PlusBuyAmounts.planMark),
      child: Stack(
        fit: StackFit.expand,
        children: [
          DecoratedBox(
            decoration: BoxDecoration(
              shape: BoxShape.circle,
              border: Border.all(color: c.textSubtle, width: Hairlines.ring),
            ),
          ),
          KeptOpacity(
            opacity: picked ? 1 : 0,
            duration: AppDurations.durationFast,
            curve: AppEasing.easeSettle,
            child: DecoratedBox(
              decoration: BoxDecoration(shape: BoxShape.circle, color: c.plum),
              child: Center(
                child: KeptScale(
                  scale: picked || still ? 1 : PlusBuyAmounts.popFrom,
                  duration: AppDurations.durationFast,
                  curve: AppEasing.easePop,
                  child: AppIcon(
                    AppIcons.check,
                    size: PlusBuyAmounts.planCheck,
                    color: c.onPlum,
                  ),
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _Saves extends StatelessWidget {
  const _Saves({required this.percent});

  final int percent;

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    return DecoratedBox(
      decoration: BoxDecoration(
        color: c.mintTint,
        borderRadius: BorderRadius.circular(AppRadii.radiusPill),
      ),
      child: ConstrainedBox(
        constraints: const BoxConstraints(minHeight: AppSizes.chipSm),
        child: Padding(
          padding: const EdgeInsets.symmetric(
            horizontal: PlusBuyAmounts.savePadding,
          ),
          child: Center(
            widthFactor: 1,
            heightFactor: 1,
            child: Text(
              AppLocalizations.of(context).plusBuySave(percent),
              style: AppTextStyles.captionStrong.copyWith(color: c.mintInk),
            ),
          ),
        ),
      ),
    );
  }
}
