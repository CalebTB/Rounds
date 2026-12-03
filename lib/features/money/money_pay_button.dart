import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import '../../core/connectivity/connectivity_providers.dart';
import '../../core/navigation/app_routes.dart';
import '../../core/widgets/widgets.dart';
import '../../l10n/generated/app_localizations.dart';

/// Pay on the row of someone you owe (MvpMoney, MvpHome's Balances): the
/// small coral button, which opens Settle up with them inside the tab the
/// row is on ([tabRoot]), keeping the tab bar.
///
/// Off while the phone is offline (Caleb, Dec 1): it shows disabled and
/// can't be tapped. Still loading whether it is online counts as online.
class MoneyPayButton extends ConsumerWidget {
  const MoneyPayButton({
    super.key,
    required this.tabRoot,
    required this.personId,
  });

  /// The root path of the tab the row is on: `AppRoutes.money` or `home`.
  final String tabRoot;
  final String personId;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final online = ref.watch(isOnlineProvider).value ?? true;
    return AppButton(
      label: AppLocalizations.of(context).moneyTabPay,
      size: AppButtonSize.small,
      tone: AppButtonTone.accent,
      onPressed: online
          ? () => context.go(AppRoutes.settleOn(tabRoot, personId))
          : null,
    );
  }
}
