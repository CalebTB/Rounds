import 'package:material_ui/material_ui.dart';

import '../../core/navigation/app_routes.dart';
import '../../core/theme/theme.dart';
import '../../core/widgets/widgets.dart';
import '../../l10n/generated/app_localizations.dart';
import '../crew/crew_group.dart';
import '../money/balance.dart';
import '../money/pay_links.dart';
import '../money/pay_links_card.dart';
import '../money/person_balance_row.dart';
import 'member_square_row.dart';

/// The money part of someone else's profile (MvpMember, MvpMemberNoPay),
/// each part `space-5` under what is above it:
///
/// - "Pay Jordan": their pay links, Venmo and Cash App with Open, Zelle
///   with Copy, opening with no amount filled in (`PayLinksCard`); with
///   none, "No pay links yet" in their place;
/// - "Between you two": a row for each side something is unpaid on,
///   "You owe Jordan · Cabin weekend · $18 · Pay" and "Jordan owes you …
///   · Nudge", both when it goes both ways (`PersonBalanceRow`), opening
///   Settle up and Owed to you inside the Crew tab; or, with nothing owed
///   either way, "All square" (`MemberSquareRow`).
///
/// Offline ([online] false), Open, Copy, Pay and Nudge are off.
class MemberMoney extends StatelessWidget {
  const MemberMoney({
    super.key,
    required this.personId,
    required this.name,
    required this.links,
    required this.overview,
    required this.crew,
    required this.online,
    required this.onStale,
  });

  final String personId;

  /// Their first name.
  final String name;
  final PayLinks links;

  /// Everything you owe and are owed, for their balance.
  final MoneyOverview overview;

  /// The group, for their face's colour.
  final CrewGroup crew;
  final bool online;

  /// Reads the money again, when a nudge finds it out of date.
  final VoidCallback onStale;

  @override
  Widget build(BuildContext context) {
    final strings = AppLocalizations.of(context);
    final balance = overview.balanceWith(personId);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Padding(
          padding: const EdgeInsets.only(top: AppSpacing.space5),
          child: PayLinksCard(
            label: strings.memberMoneyPayHeading(name),
            name: name,
            links: links,
            enabled: online,
          ),
        ),
        Padding(
          padding: const EdgeInsets.only(top: AppSpacing.space5),
          child: AppListGroup(
            label: strings.memberMoneyBetweenHeading,
            children: [
              if (balance == null || balance.square)
                const MemberSquareRow()
              else
                UnfoldingList(
                  children: [
                    for (final side in PersonBalanceRow.sidesOf(balance))
                      PersonBalanceRow(
                        key: ValueKey(side),
                        balance: balance,
                        side: side,
                        overview: overview,
                        crew: crew,
                        tabRoot: AppRoutes.crew,
                        onStale: onStale,
                      ),
                  ],
                ),
            ],
          ),
        ),
      ],
    );
  }
}
