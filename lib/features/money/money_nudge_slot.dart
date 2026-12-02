import 'dart:async';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../core/clock/clock_provider.dart';
import '../../core/connectivity/connectivity_providers.dart';
import '../../core/widgets/widgets.dart';
import '../../l10n/generated/app_localizations.dart';
import 'money_failure.dart';
import 'money_nudge_controller.dart';

/// Nudge on the row of someone who owes you (MvpMoney's Owed to you,
/// MvpExpenseMine, Home's Balances): one tap reminds them of everything
/// they owe you (`MoneyNudgeController`, Motion 12 · Nudge), at most once a
/// day. Once it lands, or if they were nudged in the last 24 hours
/// ([nudgedAt], from `Balance.nudgedAt`), it reads "Nudged"
/// (`NudgeButton`).
///
/// Off while the phone is offline (Caleb, Dec 1): "Nudge" shows disabled.
/// A nudge that doesn't go says so in a toast, as the guest list's does
/// (`NudgeSlot`):
///   * already nudged today: the button shows Nudged, and the toast says
///     so;
///   * they owe you nothing now: the list is read again ([onStale]), and
///     the toast says so;
///   * no connection: the problem toast, whose Retry sends it again;
///   * anything else, the screen is out of date: the problem toast, whose
///     Retry reads it again ([onStale]).
class MoneyNudgeSlot extends ConsumerStatefulWidget {
  const MoneyNudgeSlot({
    super.key,
    required this.personId,
    required this.name,
    required this.nudgedAt,
    required this.onStale,
  });

  final String personId;

  /// Their first name, for the toasts and screen readers.
  final String name;

  /// When you last nudged them about money, in UTC; null if never.
  final DateTime? nudgedAt;

  /// Reads the list the row is on again.
  final VoidCallback onStale;

  /// How long a balance nudge lasts: the server takes one a day.
  static const nudgeLasts = Duration(hours: 24);

  @override
  ConsumerState<MoneyNudgeSlot> createState() => _MoneyNudgeSlotState();
}

class _MoneyNudgeSlotState extends ConsumerState<MoneyNudgeSlot> {
  @override
  Widget build(BuildContext context) {
    final strings = AppLocalizations.of(context);
    final id = widget.personId;
    final sends = ref.watch(moneyNudgesProvider);
    final online = ref.watch(isOnlineProvider).value ?? true;
    final last = widget.nudgedAt;
    final now = ref.watch(clockProvider).now().toUtc();
    final recently =
        last != null && now.difference(last) < MoneyNudgeSlot.nudgeLasts;
    final state = sends.sent.contains(id) || recently
        ? NudgeButtonState.nudged
        : sends.sending.contains(id)
        ? NudgeButtonState.sending
        : NudgeButtonState.ready;
    return NudgeButton(
      state: state,
      onPressed: online ? () => unawaited(_send()) : null,
      semanticLabel: strings.nudgeButtonLabel(widget.name),
      nudgedSemanticLabel: strings.nudgeButtonNudgedLabel(widget.name),
    );
  }

  Future<void> _send() async {
    final toasts = ToastHost.maybeOf(context);
    final strings = AppLocalizations.of(context);
    final name = widget.name;
    final onStale = widget.onStale;
    final problem = await ref
        .read(moneyNudgesProvider.notifier)
        .send(widget.personId);
    if (problem == null) return;
    switch (problem) {
      case MoneyFailureKind.nudgeTooSoon:
        toasts?.show(AppToastMessage.confirm(strings.nudgeTooSoon(name)));
      case MoneyFailureKind.nothingToNudge:
        if (mounted) onStale();
        toasts?.show(
          AppToastMessage.confirm(strings.moneyTabNudgeSettled(name)),
        );
      case MoneyFailureKind.offline:
        toasts?.show(
          AppToastMessage.problem(
            strings.nudgeFailed(name),
            onRetry: () {
              if (mounted) unawaited(_send());
            },
          ),
        );
      case MoneyFailureKind.notMember ||
          MoneyFailureKind.notFound ||
          MoneyFailureKind.notPayer ||
          MoneyFailureKind.alreadyPaid ||
          MoneyFailureKind.cancelled ||
          MoneyFailureKind.polling ||
          MoneyFailureKind.nothingToMark ||
          MoneyFailureKind.refused:
        toasts?.show(
          AppToastMessage.problem(
            strings.nudgeOutOfDate(name),
            onRetry: () {
              if (mounted) onStale();
            },
          ),
        );
    }
  }
}
