import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import '../../core/navigation/app_routes.dart';
import '../../core/theme/theme.dart';
import '../../core/widgets/widgets.dart';
import '../../l10n/generated/app_localizations.dart';
import '../crew/crew_group.dart';
import '../money/balance.dart';
import '../money/balance_side.dart';
import '../money/money_face.dart';
import '../money/money_nudge_slot.dart';
import '../money/money_pay_button.dart';
import '../money/money_words.dart';

/// "You owe" or "Owed to you" on the Money tab (MvpMoney): the `overline`
/// label, `space-5` under what is above it, over one row per person with
/// something unpaid on that [side] (`BalanceRow`): their face, their name,
/// the events it is for ("Cabin weekend"; "Pizza night, Friendsgiving"),
/// the amount, and Pay or Nudge.
///
/// A row of someone you owe opens Settle up with them, as Pay does; a row
/// of someone who owes you opens Owed to you. Both open inside the Money
/// tab, keeping the tab bar. A person can be on both sides: nothing is
/// netted.
///
/// A row that lands unfolds and one that is paid folds away
/// (`UnfoldingList`, Motions 6 and 16); its amount rolls when it changes.
class BalanceSection extends StatelessWidget {
  const BalanceSection({
    super.key,
    required this.side,
    required this.overview,
    required this.crew,
    required this.onStale,
  });

  final BalanceSide side;
  final MoneyOverview overview;
  final CrewGroup crew;

  /// Reads the tab again, when a nudge finds it out of date.
  final VoidCallback onStale;

  /// Whether anyone is on [side] of [overview].
  static bool hasRows(MoneyOverview overview, BalanceSide side) =>
      overview.balances.any((b) => b.centsOn(side) > 0);

  @override
  Widget build(BuildContext context) {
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
                  _row(context, strings, balance, owedToYou),
            ],
          ),
        ],
      ),
    );
  }

  Widget _row(
    BuildContext context,
    AppLocalizations strings,
    Balance balance,
    bool owedToYou,
  ) {
    final id = balance.personId;
    final amount = strings.amount(balance.centsOn(side));
    final events = overview.eventTitlesWith(id, side);
    return BalanceRow(
      key: ValueKey(id),
      leading: MoneyFace(personId: id, name: balance.name, crew: crew),
      title: balance.name,
      subtitle: events.isEmpty
          ? null
          : events.reduce(strings.moneyTabEventsJoin),
      amount: amount,
      owedToYou: owedToYou,
      semanticLabel: owedToYou
          ? strings.moneyTabRowOwesYou(balance.name, amount)
          : strings.moneyTabRowYouOwe(balance.name, amount),
      action: owedToYou
          ? MoneyNudgeSlot(
              personId: id,
              name: balance.name,
              nudgedAt: balance.nudgedAt,
              onStale: onStale,
            )
          : MoneyPayButton(tabRoot: AppRoutes.money, personId: id),
      onTap: () => context.go(
        owedToYou
            ? AppRoutes.owedOn(AppRoutes.money, id)
            : AppRoutes.settleOn(AppRoutes.money, id),
      ),
    );
  }
}
