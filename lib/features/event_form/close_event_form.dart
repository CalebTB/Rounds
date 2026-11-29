import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import '../../core/navigation/app_routes.dart';

/// Closes Create event or Edit event, back to the screen it rose over.
/// Opened straight, with nothing under it, it goes to [orElse] instead:
/// Home unless named.
///
/// It asks nothing: Cancel asks first through the form when something
/// would be thrown away (`EventFormPageState.cancel`, decision 22), and a
/// save closes it once it is kept.
void closeEventForm(BuildContext context, {String orElse = AppRoutes.home}) {
  if (context.canPop()) {
    context.pop();
  } else {
    context.go(orElse);
  }
}
