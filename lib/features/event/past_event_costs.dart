import 'dart:async';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../core/auth/auth_providers.dart';
import '../../core/setup/setup_gate.dart';
import '../../core/theme/theme.dart';
import '../../core/widgets/widgets.dart';
import '../../l10n/generated/app_localizations.dart';
import '../crew/crew_providers.dart';
import '../event_pay/event_dues.dart';
import '../event_pay/event_pay_sheet.dart';
import '../money/expense.dart';
import '../money/money_providers.dart';
import 'costs_words.dart';
import 'open_event_cost.dart';

/// A past event's costs (MvpEventPast), under Who came: a section card for
/// each, newest first, `space-3` apart and above, with what it was for in
/// `headline`, who paid and each share under it in `footnote` and
/// `text-muted` ("Sam paid $64 · $8 each"), and, once every share is paid,
/// the compact `positive` Settled chip with its check at the end, going
/// under the words when they would crowd it (`TextAndEnd`). Each card
/// opens its cost's Expense screen in the tab the page is in; one the
/// signed-in person still owes a share of opens the pay sheet instead
/// (`showEventPaySheet`, money-1), the card looking the same.
///
/// The payer is named from the group's members, as the rest of the page
/// names them; "You" for your own, and "Someone" for a payer who left. The
/// costs wait for the group to have read, so a payer who is still in the
/// group is never "Someone" for a moment.
///
/// With no costs, or while they or the group read, or when they can't,
/// nothing shows.
class PastEventCosts extends ConsumerWidget {
  const PastEventCosts({super.key, required this.eventId});

  final String eventId;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final read = ref.watch(eventCostsProvider(eventId)).value ?? const [];
    final personId = ref.watch(currentPersonProvider)?.id;
    final groupId = ref.watch(currentGroupIdProvider);
    final crew = groupId == null
        ? null
        : ref.watch(crewGroupProvider(groupId)).value;
    // Someone else's cost names its payer from the group: held until the
    // group has read.
    final waiting =
        crew == null && read.any((cost) => cost.payerId != personId);
    final costs = waiting ? const <Expense>[] : read;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      mainAxisSize: MainAxisSize.min,
      children: [
        for (final cost in costs)
          Padding(
            key: ValueKey(cost.id),
            padding: const EdgeInsets.only(top: AppSpacing.space3),
            child: _PastCost(
              cost: cost,
              personId: personId,
              payerName: crew?.member(cost.payerId)?.firstName,
            ),
          ),
      ],
    );
  }
}

class _PastCost extends StatelessWidget {
  const _PastCost({
    required this.cost,
    required this.personId,
    required this.payerName,
  });

  final Expense cost;
  final String? personId;
  final String? payerName;

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    final strings = AppLocalizations.of(context);
    final words = Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      mainAxisSize: MainAxisSize.min,
      children: [
        Semantics(
          header: true,
          child: OneWordFits(
            cost.note,
            style: AppTextStyles.headline.copyWith(color: c.text),
          ),
        ),
        Text(
          strings.costsPaidLine(cost, personId: personId, payerName: payerName),
          style: AppTextStyles.footnote.copyWith(color: c.textMuted),
        ),
      ],
    );
    return AppCard(
      kind: AppCardKind.section,
      onTap: () => unawaited(
        CostStanding.of(cost, personId) is YouOwe
            ? showEventPaySheet(context, eventId: cost.eventId)
            : openEventCost(context, eventId: cost.eventId, expenseId: cost.id),
      ),
      child: cost.settled
          ? TextAndEnd(
              text: words,
              end: AppChip(
                label: strings.costsSettled,
                tone: AppChipTone.positive,
                compact: true,
                showCheck: true,
              ),
            )
          : Align(alignment: AlignmentDirectional.centerStart, child: words),
    );
  }
}
