import 'package:go_router/go_router.dart';

import '../../../core/navigation/app_routes.dart';
import '../../../core/navigation/fade_page.dart';
import '../shared/photo_places.dart';
import 'photo_viewer_screen.dart';

/// One photo's route (`AppRoutes.photo`), over everything. The router lists
/// it; how it opens is decided here (Motion 53, photos-1 Part C). Until
/// then it fades.
GoRoute photoViewerRoute() => GoRoute(
  path: AppRoutes.photoPattern,
  pageBuilder: (context, state) => fadePage(
    state,
    PhotoViewerScreen(
      eventId: state.pathParameters[AppRoutes.eventIdParameter]!,
      photoId: state.pathParameters[AppRoutes.photoIdParameter]!,
      places: switch (state.extra) {
        final PhotoPlaces places => places,
        _ => null,
      },
    ),
  ),
);
