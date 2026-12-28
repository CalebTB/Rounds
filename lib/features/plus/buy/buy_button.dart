import 'package:material_ui/material_ui.dart';

import '../../../core/theme/theme.dart';
import '../../../core/widgets/widgets.dart';
import '../../../l10n/generated/app_localizations.dart';
import '../pass/group_pass.dart';
import 'buy_state.dart';

/// The Buy screen's one button: "Get Rounds+ for $24.99 a year", working
/// until it is on; Try again when Apple gave no prices; and Close where
/// there is nothing to buy. Its words change with a fade (Motion 66).
class BuyButton extends StatelessWidget {
  const BuyButton({
    super.key,
    required this.state,
    required this.onBuy,
    required this.onTryAgain,
    required this.onClose,
  });

  final BuyState state;
  final VoidCallback onBuy;
  final VoidCallback onTryAgain;
  final VoidCallback onClose;

  @override
  Widget build(BuildContext context) {
    final strings = AppLocalizations.of(context);
    final button = switch (state.phase) {
      BuyPhase.selling || BuyPhase.paying => switch (state.prices) {
        BuyPrices.asking => _working(strings.plusBuyAsking),
        BuyPrices.unreachable => _button(strings.plusBuyTryAgain, onTryAgain),
        BuyPrices.refused => _button(strings.sheetClose, onClose),
        BuyPrices.here => _button(
          switch (state.plan) {
            PassPlan.yearly => strings.plusBuyGetYearly(state.picked!.price),
            PassPlan.monthly => strings.plusBuyGetMonthly(state.picked!.price),
          },
          state.restoring ? () {} : onBuy,
          working: strings.plusBuyTurningOn,
          loading: state.phase == BuyPhase.paying,
        ),
      },
      BuyPhase.slow ||
      BuyPhase.waiting ||
      BuyPhase.taken ||
      BuyPhase.onlyIphone ||
      BuyPhase.thanks => _button(strings.sheetClose, onClose),
    };
    return KeptSwitcher(
      duration: AppDurations.durationFast,
      switchInCurve: AppEasing.easeSettle,
      // The one before stays whole under the one fading in over it, so the
      // plum they share never thins.
      switchOutCurve: const Threshold(0),
      child: button,
    );
  }

  static Widget _working(String label) => AppButton(
    key: ValueKey(label),
    label: label,
    onPressed: null,
    loading: true,
    loadingLabel: label,
  );

  static Widget _button(
    String label,
    VoidCallback onPressed, {
    String? working,
    bool loading = false,
  }) => AppButton(
    key: ValueKey(label),
    label: label,
    onPressed: onPressed,
    loading: loading,
    loadingLabel: working,
  );
}
