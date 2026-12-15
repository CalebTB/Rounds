import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../core/auth/auth_providers.dart';
import '../../core/theme/theme.dart';
import '../../core/widgets/widgets.dart';
import '../../l10n/generated/app_localizations.dart';
import '../money/money_crew.dart';
import '../money/money_providers.dart';
import '../money/money_scope.dart';
import '../settle/mark_paid_controller.dart';
import 'event_dues.dart';
import 'event_pay_words.dart';
import 'pay_due_section.dart';

/// Opens the pay sheet for the event with [eventId] (V2CostPay, money-1):
/// what the signed-in person still owes on it, as a Rounds sheet (Motion
/// 10). "You owe Jordan $15.00" over "Friendsgiving · turkey and
/// groceries", then the ways to pay Jordan and Mark as paid
/// (`PayDueSection`). Owing more than one person, it reads "You owe
/// $27.00" over the event's name, and each person has their own part,
/// `space-6` apart, each cost on its own line.
///
/// The event page's Costs card opens it, and a chat card can (Chat piece
/// 5): it needs only the event's id. It reads the event's costs, as the
/// card does (`eventCostsProvider`), and names the payers from the crew
/// money screens use (`moneyCrewOf`), "Someone" for one who left.
///
/// Inside the sheet, money is counted on this event alone
/// (`MoneyScope.event`), so Mark as paid and Undo touch only its shares.
/// Its toasts show inside it. Once it closes the costs are read again.
///
/// Completes with false, opening nothing, when nothing is owed on the
/// event or its costs can't be read.
Future<bool> showEventPaySheet(
  BuildContext context, {
  required String eventId,
}) async {
  final container = ProviderScope.containerOf(context, listen: false);
  final strings = AppLocalizations.of(context);
  final me = container.read(currentPersonProvider)?.id;
  final costs = container.listen(eventCostsProvider(eventId).future, (_, _) {});
  final List<EventDue> dues;
  final String eventTitle;
  try {
    final read = await costs.read();
    dues = eventDues(read, me);
    eventTitle = read.isEmpty ? '' : read.first.eventTitle;
  } on Object {
    return false;
  } finally {
    costs.close();
  }
  if (dues.isEmpty || !context.mounted) return false;
  final crewOf = moneyCrewOf(container.read(moneyScopeProvider));
  final crew = crewOf == null ? null : container.read(crewOf).value;
  String nameOf(String id) =>
      crew?.member(id)?.firstName ?? strings.costsSomeone;
  await showAppSheet<void>(
    context: context,
    title: strings.payTitle(dues, nameOf),
    subtitle: strings.paySubtitle(dues, eventTitle),
    builder: (_) => ProviderScope(
      overrides: [
        moneyScopeProvider.overrideWithValue(MoneyScope.event(eventId)),
        markPaidProvider,
        balanceItemsProvider,
      ],
      child: ToastHost(
        child: EventPayParts(dues: dues, nameOf: nameOf, eventId: eventId),
      ),
    ),
  );
  container.invalidate(eventCostsProvider(eventId));
  return true;
}

/// The sheet's parts, one per person owed.
class EventPayParts extends StatelessWidget {
  const EventPayParts({
    super.key,
    required this.dues,
    required this.nameOf,
    required this.eventId,
  });

  final List<EventDue> dues;
  final String Function(String personId) nameOf;
  final String eventId;

  @override
  Widget build(BuildContext context) {
    final several = dues.length > 1;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      mainAxisSize: MainAxisSize.min,
      spacing: AppSpacing.space6,
      children: [
        for (final due in dues)
          PayDueSection(
            key: ValueKey(due.payerId),
            due: due,
            name: nameOf(due.payerId),
            eventId: eventId,
            heading: several,
            listCosts: several || due.shares.length > 1,
          ),
      ],
    );
  }
}
