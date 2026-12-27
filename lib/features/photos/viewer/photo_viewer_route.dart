import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import '../../../core/navigation/app_routes.dart';
import '../../../core/theme/theme.dart';
import '../../../core/widgets/widgets.dart';
import 'photo_opening.dart';
import 'photo_viewer_screen.dart';

/// One photo's route (`AppRoutes.photo`), over everything. The router
/// lists it; how it opens is decided here (Motion 53).
GoRoute photoViewerRoute() => GoRoute(
  path: AppRoutes.photoPattern,
  pageBuilder: (context, state) => PhotoViewerPage(
    key: state.pageKey,
    name: state.name,
    child: PhotoViewerScreen(
      eventId: state.pathParameters[AppRoutes.eventIdParameter]!,
      photoId: state.pathParameters[AppRoutes.photoIdParameter]!,
      opening: switch (state.extra) {
        final PhotoOpening opening => opening,
        _ => null,
      },
    ),
  ),
);

/// The open photo's page. The screen under it stays, showing through as
/// the photo comes out of its tile and goes back (Motion 53), so the page
/// is see-through and adds nothing of its own: [child] draws the whole
/// way in and out from the route's run, which goes evenly from 0 to 1 in
/// `durationBase`, or in `durationFast` with Reduce Motion on, where the
/// way is the fast crossfade. It closes with why, when it closed by
/// itself ([PhotoLeft]).
class PhotoViewerPage extends Page<PhotoLeft> {
  const PhotoViewerPage({super.key, super.name, required this.child});

  final Widget child;

  @override
  Route<PhotoLeft> createRoute(BuildContext context) => _PhotoViewerRoute(this);
}

class _PhotoViewerRoute extends PageRoute<PhotoLeft>
    with KeepsMotionLength<PhotoLeft> {
  _PhotoViewerRoute(PhotoViewerPage page) : super(settings: page);

  PhotoViewerPage get _page => settings as PhotoViewerPage;

  bool get _still {
    final over = navigator;
    return over != null && ReduceMotion.isOn(over.context);
  }

  @override
  bool get opaque => false;

  @override
  Duration get transitionDuration =>
      _still ? MotionPlan.fade.duration : AppDurations.durationBase;

  @override
  Duration get reverseTransitionDuration => transitionDuration;

  @override
  Color? get barrierColor => null;

  @override
  String? get barrierLabel => null;

  @override
  bool get maintainState => true;

  /// The screen under stays as it is, and nothing moves this one aside:
  /// its own sheets rise over it.
  @override
  bool canTransitionTo(TransitionRoute<dynamic> nextRoute) => false;

  @override
  bool canTransitionFrom(TransitionRoute<dynamic> previousRoute) => false;

  @override
  Widget buildPage(
    BuildContext context,
    Animation<double> animation,
    Animation<double> secondaryAnimation,
  ) => Semantics(
    scopesRoute: true,
    explicitChildNodes: true,
    child: _page.child,
  );

  @override
  Widget buildTransitions(
    BuildContext context,
    Animation<double> animation,
    Animation<double> secondaryAnimation,
    Widget child,
  ) => child;
}
