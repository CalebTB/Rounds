import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import '../../core/navigation/app_routes.dart';
import '../../core/theme/theme.dart';
import '../../core/widgets/widgets.dart';
import '../../l10n/generated/app_localizations.dart';
import '../crew/crew_group.dart';
import '../money/balance.dart';
import '../money/balance_side.dart';
import '../money/cost_kind.dart';
import '../money/money_words.dart';
import '../money/pass_cost_words.dart';
import 'activity_end.dart';
import 'activity_row.dart';
import 'all_square_card.dart';
import 'balance_section.dart';
import 'money_totals.dart';

/// The Money tab once it has loaded and has costs (MvpMoney,
/// MvpMoneySquare): one scrolling screen with the two totals, You owe,
/// Owed to you, then Activity, every cost you're in, newest first. With
/// nobody owing anybody, All square takes the totals' place and the two
/// sections are left out.
///
/// It follows what changes in place (Motions 6 and 16): the totals roll; a
/// balance that lands unfolds under its label, and one that is paid folds
/// away, its section with it once it was the last; a new cost lands at the
/// top of Activity; and when the last balance clears the totals fold and
/// All square unfolds in their place, its tick popping in. With Reduce
/// Motion on each is the fast crossfade.
///
/// While the phone is offline the offline banner sits on top, and Pay and
/// Nudge are off (Caleb, Dec 1).
class MoneyView extends StatefulWidget {
  const MoneyView({
    super.key,
    required this.overview,
    required this.crew,
    required this.me,
    required this.online,
    this.controller,
    this.tabRoot = AppRoutes.money,
  });

  final MoneyOverview overview;
  final CrewGroup crew;

  /// Who is signed in.
  final String me;
  final bool online;

  /// The tab's scroll position, so tapping Money again goes to the top.
  final ScrollController? controller;

  /// The tab it shows in: Money, or a one-off's Money tab (Sprint 17). A
  /// cost or a balance opens inside it.
  final String tabRoot;

  @override
  State<MoneyView> createState() => _MoneyViewState();
}

class _MoneyViewState extends State<MoneyView> {
  /// Whether the tab has shown anything owed: only then does All square
  /// arrive with Motion 6 rather than simply being there.
  late bool _sawOwing = !widget.overview.allSquare;

  @override
  void didUpdateWidget(MoneyView oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (!widget.overview.allSquare) _sawOwing = true;
  }

  @override
  Widget build(BuildContext context) {
    final strings = AppLocalizations.of(context);
    final overview = widget.overview;
    final square = overview.allSquare;
    String nameOf(String id) =>
        overview.balanceWith(id)?.name ??
        widget.crew.member(id)?.firstName ??
        strings.santaSomeoneWhoLeft;
    return CustomScrollView(
      controller: widget.controller,
      slivers: [
        SliverToBoxAdapter(
          child: ContentMargins(
            child: Padding(
              padding: const EdgeInsets.only(bottom: AppSpacing.space6),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  Unfold(
                    open: !widget.online,
                    child: const Padding(
                      padding: EdgeInsets.only(top: AppSpacing.space2),
                      child: OfflineBanner.offline(oneLine: true),
                    ),
                  ),
                  Padding(
                    padding: const EdgeInsets.only(top: AppSpacing.space3),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      children: [
                        Unfold(
                          open: square,
                          child: AllSquareCard(play: _sawOwing),
                        ),
                        Unfold(
                          open: !square,
                          child: MoneyTotals(
                            youOweCents: overview.youOweCents,
                            owedToYouCents: overview.owedToYouCents,
                          ),
                        ),
                      ],
                    ),
                  ),
                  for (final side in BalanceSide.values)
                    HeldUnfold(
                      open: BalanceSection.hasRows(overview, side),
                      child: BalanceSection(
                        side: side,
                        overview: overview,
                        crew: widget.crew,
                        tabRoot: widget.tabRoot,
                      ),
                    ),
                  AppSectionHeading(strings.moneyTabActivityHeading),
                  AppListGroup(
                    children: [
                      UnfoldingList(
                        children: [
                          for (final item in overview.activity)
                            ActivityRow(
                              key: ValueKey(item.expenseId),
                              kind: item.kind,
                              note: item.kind == CostKind.pass
                                  ? strings.passCostName
                                  : item.note,
                              detail: strings.moneyTabActivityDetail(
                                item.eventTitle ?? widget.crew.name,
                                strings.amount(item.amountCents),
                              ),
                              end: ActivityEnd.of(
                                item,
                                me: widget.me,
                                nameOf: nameOf,
                                strings: strings,
                              ),
                              onOpen: () => context.go(
                                AppRoutes.expenseOn(
                                  widget.tabRoot,
                                  item.expenseId,
                                ),
                              ),
                            ),
                        ],
                      ),
                    ],
                  ),
                ],
              ),
            ),
          ),
        ),
      ],
    );
  }
}
