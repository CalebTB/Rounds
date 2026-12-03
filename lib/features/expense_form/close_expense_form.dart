import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import '../../core/navigation/app_routes.dart';
import '../../core/navigation/under_the_form.dart';
import '../../core/widgets/widgets.dart';

/// Closes Add expense or Change expense, back to the screen it rose over:
/// the Money tab, an event page or the cost's Expense screen. Opened
/// straight, with nothing under it, it goes to the Money tab.
///
/// [message], when given, shows on the tab under it as the form goes. With
/// [deletedId] the cost was deleted, so its Expense screen, when it is
/// under the form, closes too, back to Money or the event.
void closeExpenseForm(
  BuildContext context, {
  AppToastMessage? message,
  String? deletedId,
}) {
  final router = GoRouter.of(context);
  final toasts = UnderTheForm.toasts(router);
  final expenseUnder =
      deletedId != null &&
      _locations(
        router.routerDelegate.currentConfiguration.matches,
      ).any((at) => at.endsWith('/${AppRoutes.expenseSegment}/$deletedId'));
  if (context.canPop()) {
    context.pop();
  } else {
    context.go(AppRoutes.money);
  }
  if (!expenseUnder) {
    if (message != null) toasts?.show(message);
    return;
  }
  // Once the form is off the list, the Expense screen is on top; the
  // message waits for it to go too.
  WidgetsBinding.instance.addPostFrameCallback((_) {
    if (router.canPop()) router.pop();
    if (message != null) toasts?.show(message);
  });
}

/// Every place in [matches], the tabs' and the pushed ones' included.
Iterable<String> _locations(List<RouteMatchBase> matches) sync* {
  for (final match in matches) {
    yield match.matchedLocation;
    if (match is ShellRouteMatch) yield* _locations(match.matches);
    if (match is ImperativeRouteMatch) yield* _locations(match.matches.matches);
  }
}
