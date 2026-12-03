import 'package:material_ui/material_ui.dart';

import '../../l10n/generated/app_localizations.dart';
import '../money/balance_side.dart';
import 'balance_screen.dart';
import 'owed_page.dart';

/// Owed to you by a person (MvpOwed, MvpOwedNudged): what they owe you,
/// each share, Nudge and Mark as paid, which clears every share they owe
/// you at once, with the same Paid state and Undo as Settle up. Pushed
/// inside the tab it was opened from (`BalanceScreen`).
class OwedScreen extends StatelessWidget {
  const OwedScreen({super.key, required this.personId});

  final String personId;

  @override
  Widget build(BuildContext context) {
    final strings = AppLocalizations.of(context);
    return BalanceScreen(
      personId: personId,
      side: BalanceSide.owedToYou,
      failedTitle: strings.owedLoadFailedTitle,
      offlineDetail: strings.owedOfflineDetail,
      page: (context, view, paid, onMark) =>
          OwedPage(view: view, paid: paid, onMark: onMark),
    );
  }
}
