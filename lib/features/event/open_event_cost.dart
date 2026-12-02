import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import '../../core/navigation/app_routes.dart';
import '../../core/navigation/expense_back.dart';
import '../money/money_providers.dart';
import 'event_tab.dart';

/// Opens a cost's Expense screen (MvpExpense) from its event's page, inside
/// the tab the page is in, Home or Events, keeping the tab bar ("It opens
/// from the Costs card on the event"), and reads the event's costs again
/// once it closes: the cost may have been changed or deleted there.
Future<void> openEventCost(
  BuildContext context, {
  required String eventId,
  required String expenseId,
}) async {
  final container = ProviderScope.containerOf(context, listen: false);
  await GoRouter.of(context).push<void>(
    AppRoutes.expenseOn(
      EventTab.of(context).root,
      expenseId,
      back: ExpenseBack.event,
    ),
  );
  container.invalidate(eventCostsProvider(eventId));
}
