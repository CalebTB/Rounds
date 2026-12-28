import 'dart:async';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import '../../core/navigation/app_routes.dart';
import '../../core/navigation/group_landing.dart';
import '../../core/state/while_shown.dart';
import '../../core/theme/theme.dart';
import '../../core/widgets/widgets.dart';
import '../../l10n/generated/app_localizations.dart';
import '../crew/crew_group.dart';
import '../crew/crew_providers.dart';
import '../money/money_words.dart';
import 'open_pass_split.dart';
import 'pass_cost.dart';
import 'pass_split_providers.dart';
import 'pass_split_screen.dart';

/// The split's row on the pass page, for the buyer alone.
///
/// While the charge can be split it reads "Split the cost" over "Share
/// $24.99 with The Usuals." and raises the split screen (V2PlusPassSplit).
/// Split, it reads "Split among 7" over "2 of 6 paid you back.", with what
/// is left at its end, and opens the cost in the Money tab
/// (V2PlusPassShares). The two crossfade once the split screen is all the
/// way down (Motion 70), and what is paid back changes live. Otherwise it
/// takes no room.
class PassSplitRow extends ConsumerStatefulWidget {
  const PassSplitRow({super.key, required this.groupId});

  final String groupId;

  @override
  ConsumerState<PassSplitRow> createState() => _PassSplitRowState();
}

class _PassSplitRowState extends ConsumerState<PassSplitRow> {
  /// The row last shown, kept while it folds away.
  Widget _row = const SizedBox.shrink();

  @override
  Widget build(BuildContext context) {
    final groupId = widget.groupId;
    final cost = ref.watch(shownPassCostProvider(groupId));
    final group = ref.watch(crewGroupProvider(groupId)).value;
    final row = switch (cost) {
      PassCost(isSplit: true) => _split(cost),
      PassCost(isOpen: true) when (group?.members.length ?? 0) > 1 => _open(
        cost,
        group!,
      ),
      _ => null,
    };
    if (row != null) _row = row;
    return WhileShown(
      listen: livePassCostProvider(groupId),
      child: Unfold(
        open: row != null,
        child: KeptSwitcher(
          duration: AppDurations.durationFast,
          switchInCurve: AppEasing.easeSettle,
          switchOutCurve: AppEasing.easeSettle,
          layoutBuilder: (current, previous) => Stack(
            fit: StackFit.passthrough,
            children: [...previous, ?current],
          ),
          child: _row,
        ),
      ),
    );
  }

  Widget _open(PassCost cost, CrewGroup group) {
    final strings = AppLocalizations.of(context);
    return AppListRow(
      key: const ValueKey(PassCostState.open),
      kind: AppListRowKind.setting,
      title: strings.passSplitTitle,
      subtitle: strings.passSplitRowOffer(
        strings.amount(cost.amountCents),
        group.name,
      ),
      onTap: () => unawaited(
        openPassSplit(
          context,
          PassSplitStart(
            groupId: widget.groupId,
            chargeId: cost.chargeId,
            plan: cost.plan,
            amountCents: cost.amountCents,
          ),
        ),
      ),
    );
  }

  Widget _split(PassCost cost) {
    final strings = AppLocalizations.of(context);
    final left = cost.unpaidCents;
    return AppListRow(
      key: const ValueKey(PassCostState.split),
      kind: AppListRowKind.setting,
      title: strings.passSplitAmong(cost.peopleCount),
      subtitle: strings.passSplitRowPaid(
        cost.othersPaidCount,
        cost.othersCount,
      ),
      trailing: left == 0
          ? null
          : AppRowValue(strings.passSplitRowLeft(strings.amount(left))),
      onTap: () => _openCost(cost.expenseId!),
    );
  }

  /// Opens the cost in the Money tab, of this group when another one is
  /// selected.
  void _openCost(String expenseId) {
    final place = AppRoutes.expenseOn(AppRoutes.money, expenseId);
    if (selectGroup(ref.read, widget.groupId, landOn: place)) return;
    context.go(place);
  }
}
