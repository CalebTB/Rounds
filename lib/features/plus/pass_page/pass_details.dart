import 'dart:async';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../../core/theme/theme.dart';
import '../../../core/widgets/widgets.dart';
import '../../../l10n/generated/app_localizations.dart';
import '../../pass_split/pass_split_row.dart';
import '../manage/pass_days.dart';
import '../pass/group_pass.dart';
import '../store/plus_store_providers.dart';

/// The pass's own rows (V2PlusPass): Plan, which only the buyer sees; the
/// day it renews, or ends once it won't (V2PlusPassEnding), or stays on
/// until while Apple tries the payment again (V2PlusPassGrace); splitting
/// the cost (`PassSplitRow`, plus-3); and Manage with Apple, which reads
/// Keep Rounds+ once renewal is off.
///
/// Anyone else sees the day alone (V2PlusPassMember), and nothing at all
/// while Apple tries again: only the buyer is told of that (Decided 17).
/// A phone that can't buy has no Manage (V2PlusDroidPass).
class PassDetails extends ConsumerWidget {
  const PassDetails({
    super.key,
    required this.groupId,
    required this.pass,
    required this.days,
  });

  final String groupId;
  final GroupPass pass;
  final PassDays days;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final strings = AppLocalizations.of(context);
    final until = pass.until;
    final grace = pass.state == PassState.grace;
    final keeps = !grace && !pass.renews;
    final rows = [
      if (pass.isBuyer && pass.plan != null)
        _value(strings.plusPassPlan, switch (pass.plan!) {
          PassPlan.yearly => strings.plusPassYearly,
          PassPlan.monthly => strings.plusPassMonthly,
        }),
      if (until != null && (pass.isBuyer || !grace))
        _value(
          grace
              ? strings.plusPassStays
              : pass.renews
              ? strings.plusPassRenews
              : strings.plusPassEnds,
          days.full(until),
        ),
      if (pass.isBuyer) PassSplitRow(groupId: groupId),
      if (pass.isBuyer && ref.watch(plusStoreProvider).canBuy)
        AppListRow(
          title: keeps ? strings.plusPassKeep : strings.plusPassManage,
          subtitle: keeps
              ? strings.plusPassKeepDetail
              : strings.plusPassManageDetail,
          kind: AppListRowKind.setting,
          inPlaceOfChevron: AppIcon(
            AppIcons.leavesApp,
            size: AppSizes.iconSm,
            color: context.colors.textSubtle,
          ),
          onTap: () => unawaited(ref.read(plusStoreProvider).manage()),
        ),
    ];
    if (rows.isEmpty) return const SizedBox.shrink();
    return Padding(
      padding: const EdgeInsets.only(top: AppSpacing.space3),
      child: AppListGroup(children: rows),
    );
  }

  static Widget _value(String title, String value) => AppListRow(
    title: title,
    kind: AppListRowKind.setting,
    trailing: AppRowValue(value),
  );
}
