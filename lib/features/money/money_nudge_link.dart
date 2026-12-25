import 'dart:async';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../core/clock/clock_provider.dart';
import '../../core/connectivity/connectivity_providers.dart';
import '../../core/theme/theme.dart';
import '../../core/widgets/widgets.dart';
import '../../l10n/generated/app_localizations.dart';
import 'balance_opener.dart';
import 'balance_side.dart';
import 'money_nudge_controller.dart';
import 'money_nudge_send.dart';

/// Nudge on the row of someone who owes you (MvpMoney's Owed to you,
/// MvpExpenseMine, Home's Balances, a member's "Between you two"): a tap
/// sends one reminder at once (`sendMoneyNudge`), and the button flies its
/// plane and settles into "Nudged" (Motion 12). The boards link it to Owed
/// to you; Caleb had it send instead (Dec 24), and the row opens that
/// screen, where Mark as paid is (`balanceOpener`).
///
/// Once they were nudged, from here or in the last day ([nudgedAt], from
/// `Balance.nudgedAt`, or `moneyNudgesProvider`), it reads "Nudged" in its
/// quiet look, sends nothing, and opens Owed to you as its row does.
///
/// Off while the phone is offline (Caleb, Dec 1), as Pay is: it shows
/// disabled and can't be tapped. Still loading whether it is online counts
/// as online.
///
/// It is only as wide as its word, as the boards draw it
/// (`NudgeButton.keepsWidth` false), and grows as it settles; `BalanceRow`
/// keeps room for that.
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

  /// Their first name, for the toast and screen readers.
  final String name;

  /// When you last nudged them about money, in UTC; null if never.
  final DateTime? nudgedAt;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final strings = AppLocalizations.of(context);
    final nudges = ref.watch(moneyNudgesProvider);
    final online = ref.watch(isOnlineProvider).value ?? true;
    final last = nudgedAt;
    final now = ref.watch(clockProvider).now().toUtc();
    final recently = last != null && now.difference(last) < NudgeTiming.onceIn;
    return NudgeButton(
      state: nudges.sent.contains(personId) || recently
          ? NudgeButtonState.nudged
          : nudges.sending.contains(personId)
          ? NudgeButtonState.sending
          : NudgeButtonState.ready,
      keepsWidth: false,
      onPressed: online
          ? () => unawaited(
              sendMoneyNudge(context, ref, personId: personId, name: name),
            )
          : null,
      onNudged: balanceOpener(
        context,
        ref,
        tabRoot: tabRoot,
        personId: personId,
        side: BalanceSide.owedToYou,
      ),
      semanticLabel: strings.nudgeButtonLabel(name),
      nudgedSemanticLabel: strings.nudgeButtonNudgedLabel(name),
    );
  }
}
