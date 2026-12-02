import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import '../../core/navigation/app_routes.dart';
import '../../core/widgets/widgets.dart';
import '../../l10n/generated/app_localizations.dart';
import '../crew/crew_group.dart';
import 'balance.dart';
import 'balance_side.dart';
import 'money_face.dart';
import 'money_nudge_slot.dart';
import 'money_pay_button.dart';
import 'money_words.dart';

/// One side of a balance with one person, as a row outside the Money tab
/// (MvpHome's Balances, MvpMember's "Between you two"): their face, "You
/// owe Jordan" or "Sam owes you", the events it is for ("Cabin weekend"),
/// the amount, and Pay or Nudge (`BalanceRow`).
///
/// Pay opens Settle up with them inside the tab the row is on ([tabRoot]),
/// keeping the tab bar (`MoneyPayButton`); Nudge reminds them at once,
/// once a day at most (`MoneyNudgeSlot`). Both are off while offline. The
/// row opens Settle up, or Owed to you, in the same tab.
///
/// Nothing is netted: a person owed both ways has a row for each side
/// ([sidesOf]).
class PersonBalanceRow extends StatelessWidget {
  const PersonBalanceRow({
    super.key,
    required this.balance,
    required this.side,
    required this.overview,
    required this.crew,
    required this.tabRoot,
    required this.onStale,
  });

  final Balance balance;
  final BalanceSide side;

  /// For the events each side is for (`eventTitlesWith`).
  final MoneyOverview overview;

  /// The group, for their face's colour.
  final CrewGroup crew;

  /// The root path of the tab the row is on: `AppRoutes.home` or `crew`.
  final String tabRoot;

  /// Reads the money again, when a nudge finds it out of date.
  final VoidCallback onStale;

  /// The sides [balance] has something unpaid on: you owe first, as the
  /// boards draw them.
  static List<BalanceSide> sidesOf(Balance balance) => [
    for (final side in [BalanceSide.youOwe, BalanceSide.owedToYou])
      if (balance.centsOn(side) > 0) side,
  ];

  @override
  Widget build(BuildContext context) {
    final strings = AppLocalizations.of(context);
    final id = balance.personId;
    final name = balance.name;
    final owedToYou = side == BalanceSide.owedToYou;
    final amount = strings.amount(balance.centsOn(side));
    final events = overview.eventTitlesWith(id, side);
    return BalanceRow(
      leading: MoneyFace(personId: id, name: name, crew: crew),
      title: owedToYou
          ? strings.homeBalancesRowOwesYou(name)
          : strings.homeBalancesRowYouOwe(name),
      subtitle: events.isEmpty
          ? null
          : events.reduce(strings.moneyTabEventsJoin),
      amount: amount,
      owedToYou: owedToYou,
      semanticLabel: owedToYou
          ? strings.moneyTabRowOwesYou(name, amount)
          : strings.moneyTabRowYouOwe(name, amount),
      action: owedToYou
          ? MoneyNudgeSlot(
              personId: id,
              name: name,
              nudgedAt: balance.nudgedAt,
              onStale: onStale,
            )
          : MoneyPayButton(tabRoot: tabRoot, personId: id),
      onTap: () => context.go(
        owedToYou
            ? AppRoutes.owedOn(tabRoot, id)
            : AppRoutes.settleOn(tabRoot, id),
      ),
    );
  }
}
