import 'dart:async';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../money/money_providers.dart';
import 'pass_split_form.dart';
import 'pass_split_providers.dart';
import 'pass_split_route.dart';
import 'pass_split_screen.dart';

/// Raises the split screen over the page [context] is on, and completes
/// once it is all the way down: with true when the cost changed, split or
/// taken back.
///
/// Until then the page under it keeps what it showed (`PassSplitUp`), so
/// its card or row changes in full view (Motion 70; Caleb, Dec 27, 2026:
/// the page underneath waits for the screen on top to close). Then it shows
/// the split at once, and the server is asked again behind it.
Future<bool> openPassSplit(BuildContext context, PassSplitStart start) async {
  final container = ProviderScope.containerOf(context, listen: false);
  final up = container.read(passSplitUpProvider.notifier);
  if (container.read(passSplitUpProvider) != null) return false;

  PassSplitDone? done;
  var undone = false;
  final route = PassSplitRoute(
    context,
    builder: (_) => PassSplitScreen(
      start: start,
      onDone: (split) => done = split,
      onUndone: () => undone = true,
    ),
  );
  up.opened(start.groupId);
  unawaited(Navigator.of(context, rootNavigator: true).push(route));
  await route.completed;

  final split = done;
  if (split != null || undone) {
    _show(container, start, split);
    if (split != null) {
      container.read(passSplitAnswersProvider.notifier).split(start.chargeId);
    }
  }
  up.closed();
  return split != null || undone;
}

/// Takes the group's split back, and shows it: Undo the split. Throws as
/// `PassSplitRepository.unsplit` does.
Future<void> undoPassSplit(
  ProviderContainer container,
  PassSplitStart start,
) async {
  await container.read(passSplitRepositoryProvider).unsplit(start.chargeId);
  _show(container, start, null);
}

/// Puts what this phone just did to the charge on every page that shows it,
/// a split or, with none, a split taken back, and asks the server again.
void _show(
  ProviderContainer container,
  PassSplitStart start,
  PassSplitDone? split,
) {
  final cost = passCostProvider(start.groupId);
  if (container.read(cost.exists)) {
    final shown = container.read(cost).value;
    final controller = container.read(cost.notifier);
    final expenseId = split?.expenseId;
    if (shown != null && shown.chargeId == start.chargeId) {
      if (split == null) {
        controller.changed(shown.unsplit());
      } else if (expenseId != null) {
        controller.changed(shown.splitAs(expenseId, split.amounts));
      }
    }
    unawaited(controller.readAgain());
  }
  container.invalidate(moneyOverviewProvider);
}
