import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../../core/config/app_config.dart';
import '../../../core/state/while_shown.dart';
import '../../../l10n/generated/app_localizations.dart';
import 'apple_charging_line.dart';
import 'paid_groups_providers.dart';

/// "Apple keeps charging you" in "Delete your account?"
/// (V2PlusDeleteAccount), for someone who pays for a group's Rounds+ that
/// still renews: "You pay for The Usuals", or "The Usuals and 2 more"
/// (plus-1, Decided 20), whichever group is on screen. For anyone else, and
/// while that isn't known, it is nothing.
class AccountChargingNotice extends ConsumerWidget {
  const AccountChargingNotice({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final paid = ref.watch(paidGroupsProvider).value ?? const [];
    return WhileShown(
      listen: livePaidGroupsProvider,
      child: AppleChargingLine(
        detail: paid.isEmpty
            ? null
            : AppLocalizations.of(context).plusLeavingAccountDetail(
                paid.length - 1,
                paid.first.name,
                AppConfig.appName,
              ),
      ),
    );
  }
}
