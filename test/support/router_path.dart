import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

/// Where the app's router is now: the location of the screen on top, such
/// as `/new-event` once the "+" has opened Create event.
///
/// A push leaves the configuration's `uri` on the location underneath, so
/// it reads the last match's location.
String routerPath(WidgetTester tester) {
  final router = GoRouter.of(tester.element(find.byType(Navigator).first));
  return router.routerDelegate.currentConfiguration.last.matchedLocation;
}
