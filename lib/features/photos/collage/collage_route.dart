import 'package:go_router/go_router.dart';

import '../../../core/navigation/app_routes.dart';
import '../../../core/navigation/rise_page.dart';
import 'collage_screen.dart';

/// Making a collage's route (`AppRoutes.collage`), rising over the event's
/// photos as a form does. The router lists it.
GoRoute collageRoute() => GoRoute(
  path: AppRoutes.collagePattern,
  pageBuilder: (context, state) => risePage(
    state,
    CollageScreen(eventId: state.pathParameters[AppRoutes.eventIdParameter]!),
  ),
);
