import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import '../../core/navigation/app_routes.dart';

/// Opens the theme picker over the Group settings at [context], or over the
/// pass page there, in its tab and for its group, so back comes here again.
Future<void> openGroupTheme(BuildContext context) {
  final here = GoRouterState.of(context).matchedLocation;
  const pass = '/${AppRoutes.passSegment}';
  final settings = here.endsWith(pass)
      ? here.substring(0, here.length - pass.length)
      : here;
  return context.push<void>(AppRoutes.groupThemeOver(settings));
}
