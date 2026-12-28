import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import '../../core/navigation/app_routes.dart';

/// Opens the theme picker over the Group settings at [context], in its tab
/// and for its group, so back comes here again.
Future<void> openGroupTheme(BuildContext context) => context.push<void>(
  '${GoRouterState.of(context).matchedLocation}/'
  '${AppRoutes.groupThemeSegment}',
);
