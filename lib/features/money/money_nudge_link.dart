import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import '../../core/clock/clock_provider.dart';
import '../../core/connectivity/connectivity_providers.dart';
import '../../core/navigation/app_routes.dart';
import '../../core/theme/theme.dart';
import '../../core/widgets/widgets.dart';
import '../../l10n/generated/app_localizations.dart';
import 'money_nudge_controller.dart';

/// Nudge on the row of someone who owes you (MvpMoney's Owed to you,
/// MvpExpenseMine, Home's Balances, a member's "Between you two"). It
/// doesn't send: as the boards link it, a tap opens Owed to you with them
/// inside the tab the row is on ([tabRoot]), keeping the tab bar, where
/// the wide Nudge sends and Mark as paid is (screen build notes, set 7:
/// "Pay and Nudge on Home and on a member's profile open these screens").
///
/// Once they were nudged, from here or in the last day ([nudgedAt], from
/// `Balance.nudgedAt`, or `moneyNudgesProvider`), it reads "Nudged" in its
/// quiet look, and still opens Owed to you (`NudgeButton.opens`).
///
/// Off while the phone is offline (Caleb, Dec 1), as Pay is: it shows
/// disabled and can't be tapped. Still loading whether it is online counts
/// as online.
///
/// It is only as wide as its word, as the boards draw it
/// (`NudgeButton.keepsWidth` false): holding room for "Nudged" made the
/// amount and the button take over half the row, so `BalanceRow` put
/// them under the name at the normal text size. It never settles in
/// place, since a tap opens Owed to you.
class MoneyNudgeLink extends ConsumerWidget {
  const MoneyNudgeLink({
    super.key,
    required this.tabRoot,
    required this.personId,
    required this.name,
    required this.nudgedAt,
  });

  /// The root path of the tab the row is on: `AppRoutes.money`, `home`,
  /// `events` or `crew`.
  final String tabRoot;
  final String personId;

  /// Their first name, for screen readers.
  final String name;

  /// When you last nudged them about money, in UTC; null if never.
  final DateTime? nudgedAt;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final strings = AppLocalizations.of(context);
    final sent = ref.watch(moneyNudgesProvider).sent.contains(personId);
    final online = ref.watch(isOnlineProvider).value ?? true;
    final last = nudgedAt;
    final now = ref.watch(clockProvider).now().toUtc();
    final recently = last != null && now.difference(last) < NudgeTiming.onceIn;
    return NudgeButton(
      state: sent || recently
          ? NudgeButtonState.nudged
          : NudgeButtonState.ready,
      opens: true,
      keepsWidth: false,
      onPressed: online
          ? () => context.go(AppRoutes.owedOn(tabRoot, personId))
          : null,
      semanticLabel: strings.nudgeButtonLabel(name),
      nudgedSemanticLabel: strings.nudgeButtonNudgedLabel(name),
    );
  }
}
