import 'dart:async';

import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../core/state/while_shown.dart';
import '../../core/theme/theme.dart';
import '../../core/widgets/widgets.dart';
import '../../l10n/generated/app_localizations.dart';
import 'open_pass_split.dart';
import 'pass_cost.dart';
import 'pass_split_providers.dart';
import 'pass_split_repository.dart';
import 'pass_split_screen.dart';

/// The pencil on an opened pass's cost, in its top bar, for the buyer while
/// nobody else has paid (Decided 32): a sheet with Change the split and
/// Undo the split. No board draws it; it is an event cost's pencil, and the
/// app's own sheet of choices. For anyone else, and for an event's cost, it
/// takes no room.
///
/// Change the split raises the split screen on the shares as they are. Both
/// take the old cost out of Money, so the page it is on closes after: at
/// once after Undo, and once the split screen is all the way down after a
/// change.
class PassCostMenu extends ConsumerWidget {
  const PassCostMenu({super.key, required this.expenseId});

  final String expenseId;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final groupId = ref.watch(passCostGroupProvider(expenseId)).value;
    if (groupId == null) return const SizedBox.shrink();
    final cost = ref.watch(shownPassCostProvider(groupId));
    final can = cost != null && cost.expenseId == expenseId && cost.canUnsplit;
    return WhileShown(
      listen: livePassCostProvider(groupId),
      child: !can
          ? const SizedBox.shrink()
          : AppIconButton(
              icon: AppIcons.edit,
              semanticLabel: AppLocalizations.of(context).passSplitMenu,
              onPressed: () => unawaited(_open(context, groupId, cost)),
            ),
    );
  }

  Future<void> _open(
    BuildContext context,
    String groupId,
    PassCost cost,
  ) async {
    final strings = AppLocalizations.of(context);
    final start = PassSplitStart(
      groupId: groupId,
      chargeId: cost.chargeId,
      plan: cost.plan,
      amountCents: cost.amountCents,
      amounts: {
        for (final share in cost.shares) share.personId: share.amountCents,
      },
    );
    final choice = await showAppSheet<_Choice>(
      context: context,
      title: strings.passSplitMenu,
      builder: (sheet) => AppSheetActions(
        actions: [
          AppSheetAction(
            label: strings.passSplitChange,
            icon: AppIcons.edit,
            onTap: () => Navigator.of(sheet).pop(_Choice.change),
          ),
          AppSheetAction(
            label: strings.passSplitUndo,
            icon: AppIcons.close,
            onTap: () => Navigator.of(sheet).pop(_Choice.undo),
          ),
        ],
      ),
    );
    if (choice == null || !context.mounted) return;
    final closePage = _closer(context);
    switch (choice) {
      case _Choice.change:
        if (await openPassSplit(context, start)) closePage();
      case _Choice.undo:
        await _undo(context, start, closePage);
    }
  }

  static Future<void> _undo(
    BuildContext context,
    PassSplitStart start,
    VoidCallback closePage,
  ) async {
    final strings = AppLocalizations.of(context);
    final toasts = ToastHost.maybeOf(context);
    final container = ProviderScope.containerOf(context, listen: false);
    toasts?.hide();
    PassSplitFailureKind? problem;
    try {
      await undoPassSplit(container, start).timeout(LoadingTiming.giveUpAfter);
    } on PassSplitFailure catch (failure) {
      problem = failure.kind;
    } on TimeoutException {
      problem = PassSplitFailureKind.offline;
    }
    // Undone already, by a try whose answer never came.
    if (problem == null || problem == PassSplitFailureKind.notSplit) {
      unawaited(HapticFeedback.mediumImpact());
      closePage();
      return;
    }
    toasts?.show(
      AppToastMessage.problem(
        problem == PassSplitFailureKind.sharePaid
            ? strings.passSplitUndoPaid
            : strings.passSplitUndoFailed,
        onRetry: () {
          if (context.mounted) unawaited(_undo(context, start, closePage));
        },
      ),
    );
  }

  /// Closes the page [context] is on, if it is still the one on top, even
  /// once the menu itself is gone from it.
  static VoidCallback _closer(BuildContext context) {
    final navigator = Navigator.of(context);
    final page = ModalRoute.of(context);
    return () {
      if (page != null && page.isCurrent && navigator.canPop()) navigator.pop();
    };
  }
}

enum _Choice { change, undo }
