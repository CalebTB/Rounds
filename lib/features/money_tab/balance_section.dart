import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../core/navigation/app_routes.dart';
import '../../core/theme/theme.dart';
import '../../core/widgets/widgets.dart';
import '../../l10n/generated/app_localizations.dart';
import '../crew/crew_group.dart';
import '../money/balance.dart';
import '../money/balance_opener.dart';
import '../money/balance_side.dart';
import '../money/money_face.dart';
import '../money/money_nudge_link.dart';
import '../money/money_pay_button.dart';
import '../money/money_words.dart';
import '../money/pass_cost_words.dart';

/// "You owe" or "Owed to you" on the Money tab (MvpMoney): the `overline`
/// label, `space-5` under what is above it, over one row per person with
/// something unpaid on that [side] (`BalanceRow`): their face, their name,
/// the events it is for ("Cabin weekend"; "Pizza night, Friendsgiving"),
/// the amount, and Pay or Nudge.
///
/// A tap on the row opens the balance inside the Money tab, keeping the tab
/// bar: Settle up with them, or Owed to you, where Nudge and Mark as paid
/// are (`balanceOpener`). Pay opens Settle up too, and Nudge sends the
/// nudge at once (Caleb, Dec 24). Offline all three are off. A person can
/// be on both sides: nothing is netted.
///
/// A row that lands unfolds and one that is paid folds away
/// (`UnfoldingList`, Motions 6 and 16); its amount rolls when it changes.
class BalanceSection extends ConsumerWidget {
  const BalanceSection({
    super.key,
    required this.side,
    required this.overview,
    required this.crew,
    this.tabRoot = AppRoutes.money,
  });

  final BalanceSide side;
  final MoneyOverview overview;
  final CrewGroup crew;

  /// The tab it shows in, where Settle up and Owed to you open.
  final String tabRoot;

  /// Whether anyone is on [side] of [overview].
  static bool hasRows(MoneyOverview overview, BalanceSide side) =>
      overview.balances.any((b) => b.centsOn(side) > 0);

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final strings = AppLocalizations.of(context);
    final owedToYou = side == BalanceSide.owedToYou;
    return Padding(
      padding: const EdgeInsets.only(top: AppSpacing.space5),
      child: AppListGroup(
        label: owedToYou
            ? strings.moneyTabOwedHeading
            : strings.moneyTabYouOweHeading,
        children: [
          UnfoldingList(
            children: [
              for (final balance in overview.balances)
                if (balance.centsOn(side) > 0)
                  _row(context, ref, balance, owedToYou),
            ],
          ),
        ],
      ),
    );
  }

  Widget _row(
    BuildContext context,
    WidgetRef ref,
    Balance balance,
    bool owedToYou,
  ) {
    final strings = AppLocalizations.of(context);
    final id = balance.personId;
    final amount = strings.amount(balance.centsOn(side));
    final events = overview.eventTitlesWith(
      id,
      side,
      pass: strings.passCostName,
    );
    return BalanceRow(
      key: ValueKey(id),
      leading: MoneyFace(personId: id, name: balance.name, crew: crew),
      title: balance.name,
      subtitle: events.isEmpty
          ? null
          : events.reduce(strings.moneyTabEventsJoin),
      amount: amount,
      owedToYou: owedToYou,
      onTap: balanceOpener(
        context,
        ref,
        tabRoot: tabRoot,
        personId: id,
        side: side,
      ),
      semanticLabel: owedToYou
          ? strings.moneyTabRowOwesYou(balance.name, amount)
          : strings.moneyTabRowYouOwe(balance.name, amount),
      action: owedToYou
          ? MoneyNudgeLink(
              tabRoot: tabRoot,
              personId: id,
              name: balance.name,
              nudgedAt: balance.nudgedAt,
            )
          : MoneyPayButton(tabRoot: tabRoot, personId: id),
    );
  }
}
