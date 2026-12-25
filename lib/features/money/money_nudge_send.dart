import 'dart:async';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../core/widgets/widgets.dart';
import '../../l10n/generated/app_localizations.dart';
import 'money_nudge_controller.dart';
import 'money_repository.dart';

/// Sends [personId] a balance nudge (`moneyNudgesProvider`), from a row's
/// Nudge or Owed to you's wide one. One that didn't get through says so in
/// a toast, whose Retry sends it again; one refused because they had one
/// today says nothing, as the button then reads "Nudged".
///
/// With [confirms], "Nudge sent to Sam" shows once it lands. A row leaves
/// that to its button, whose plane flies as it settles into "Nudged"
/// (Motion 12), as the guest list does.
Future<void> sendMoneyNudge(
  BuildContext context,
  WidgetRef ref, {
  required String personId,
  required String name,
  bool confirms = false,
}) async {
  final strings = AppLocalizations.of(context);
  final toasts = ToastHost.maybeOf(context);
  final problem = await ref.read(moneyNudgesProvider.notifier).send(personId);
  if (problem == null) {
    if (confirms) {
      toasts?.show(AppToastMessage.confirm(strings.owedNudgeSent(name)));
    }
  } else if (problem != MoneyFailureKind.nudgeTooSoon) {
    toasts?.show(
      AppToastMessage.problem(
        strings.nudgeFailed(name),
        onRetry: () {
          toasts.hide();
          if (!context.mounted) return;
          unawaited(
            sendMoneyNudge(
              context,
              ref,
              personId: personId,
              name: name,
              confirms: confirms,
            ),
          );
        },
      ),
    );
  }
}
