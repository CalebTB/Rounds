import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../core/navigation/app_routes.dart';
import '../../core/navigation/tab_switch.dart';
import '../../core/widgets/widgets.dart';
import '../../l10n/generated/app_localizations.dart';
import '../crew/crew_group.dart';
import '../money/balance.dart';
import '../money/balance_side.dart';
import '../money/money_providers.dart';
import '../money/person_balance_row.dart';

/// How many balance rows Home shows: MvpHome and MvpHomeOffline draw two,
/// one each way, and Home's other lists stop at three (the next three
/// events, Crew's next three birthdays). Settle up, in the heading, opens
/// the rest on the Money tab.
const homeBalancesShown = 3;

/// The rows Home's Balances lists, at most [homeBalancesShown]: everyone
/// you owe first, then everyone who owes you, each in the overview's
/// order. Nothing is netted, so a person owed both ways has a row in each.
List<(Balance, BalanceSide)> homeBalanceRowsOf(MoneyOverview overview) => [
  for (final side in [BalanceSide.youOwe, BalanceSide.owedToYou])
    for (final balance in overview.balances)
      if (balance.centsOn(side) > 0) (balance, side),
].take(homeBalancesShown).toList();

/// Balances on Home, under Coming up (MvpHome, MvpHomeOffline; build notes,
/// set 2): the `title-2` heading with Settle up at its end, which switches
/// to the Money tab as tapping Money in the tab bar does (`TabSwitch`),
/// then a list group of rows: "You owe Jordan · Cabin weekend · $18 ·
/// Pay" and "Sam owes you · Pizza night · $12 · Nudge"
/// (`PersonBalanceRow`). Pay opens Settle up in the Home tab, and Nudge
/// Owed to you; the rows themselves aren't tappable. Offline, Pay and
/// Nudge are off.
///
/// With nothing owed either way the section isn't there. It shows once the
/// money read lands, unfolding under Coming up, and folds away with its
/// last rows still in it when the last balance clears (`HeldUnfold`); a
/// money read
/// that fails leaves it out rather than failing Home, and a pull down or a
/// change heard live reads it again. A later read that fails keeps what
/// shows. Offline with Home's saved plans, it shows their saved overview
/// while the read has nothing.
class HomeBalances extends ConsumerWidget {
  const HomeBalances({super.key, required this.crew, this.saved});

  /// The group, for the faces' colours.
  final CrewGroup crew;

  /// The money overview saved with Home's plans, shown while the money
  /// read has nothing: offline, from the saved plans (MvpHomeOffline).
  final MoneyOverview? saved;

  /// Whether [overview], as read so far, gives Home a Balances section.
  static bool shows(MoneyOverview? overview) =>
      overview != null && overview.balances.isNotEmpty;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final strings = AppLocalizations.of(context);
    final overview = ref.watch(moneyOverviewProvider).value ?? saved;
    final open = shows(overview);
    // Folding away once the last balance clears, it keeps its last look,
    // as the Money tab's sections do (`HeldUnfold`).
    return HeldUnfold(
      open: open,
      child: !open
          ? const SizedBox.shrink()
          : Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                AppSectionHeading(
                  strings.homeBalancesHeading,
                  linkLabel: strings.homeBalancesSettleUp,
                  // The tab bar's own switch, so it crossfades as a tap on
                  // Money does (Motion 9), landing on the tab's root.
                  onLink: () =>
                      TabSwitch.of(context).open(AppRoutes.money, toRoot: true),
                ),
                AppListGroup(
                  children: [
                    UnfoldingList(
                      children: [
                        for (final (balance, side) in homeBalanceRowsOf(
                          overview!,
                        ))
                          PersonBalanceRow(
                            key: ValueKey('${balance.personId}-${side.name}'),
                            balance: balance,
                            side: side,
                            overview: overview,
                            crew: crew,
                            tabRoot: AppRoutes.home,
                          ),
                      ],
                    ),
                  ],
                ),
              ],
            ),
    );
  }
}
