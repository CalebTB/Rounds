import 'package:material_ui/material_ui.dart';

import '../../l10n/generated/app_localizations.dart';
import '../money/balance_side.dart';
import 'balance_screen.dart';
import 'settle_page.dart';

/// Settle up with a person (MvpSettle, MvpSettleZelle, MvpSettlePaid,
/// Motion 6): what you owe them, each share, their pay links and Mark as
/// paid, which clears every share you owe them at once (build notes, set
/// 7). Pushed inside the tab it was opened from (`BalanceScreen`).
class SettleScreen extends StatelessWidget {
  const SettleScreen({super.key, required this.personId});

  final String personId;

  @override
  Widget build(BuildContext context) {
    final strings = AppLocalizations.of(context);
    return BalanceScreen(
      personId: personId,
      side: BalanceSide.youOwe,
      failedTitle: strings.settleLoadFailedTitle,
      offlineDetail: strings.settleOfflineDetail,
      page: (context, view, paid, onMark) =>
          SettlePage(view: view, paid: paid, onMark: onMark),
    );
  }
}
