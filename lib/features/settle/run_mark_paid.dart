import 'dart:async';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../core/widgets/widgets.dart';
import '../../l10n/generated/app_localizations.dart';
import 'mark_paid_controller.dart';

/// Marks one side of a balance paid ([mark] true), or undoes the mark, as
/// Settle up's and Owed to you's Mark as paid and the Paid state's Undo do
/// (`markPaidProvider`). One that didn't get through says so in a problem
/// toast whose Retry runs it again, while the screen at [context] shows.
Future<void> runMarkPaid(
  BuildContext context,
  WidgetRef ref,
  BalanceKey key, {
  required bool mark,
}) async {
  final strings = AppLocalizations.of(context);
  final toasts = ToastHost.maybeOf(context);
  final controller = ref.read(markPaidProvider(key).notifier);
  final outcome = mark ? await controller.mark() : await controller.undo();
  if (outcome != PaidOutcome.failed || !context.mounted) return;
  toasts?.show(
    AppToastMessage.problem(
      mark ? strings.settleMarkFailed : strings.settleUndoFailed,
      onRetry: () {
        toasts.hide();
        if (context.mounted) {
          unawaited(runMarkPaid(context, ref, key, mark: mark));
        }
      },
    ),
  );
}
