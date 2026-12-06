import 'package:flutter_test/flutter_test.dart';
import 'package:rounds/core/launch/launch_check.dart';
import 'package:rounds/core/navigation/app_routes.dart';
import 'package:rounds/core/navigation/app_tabs.dart';
import 'package:rounds/core/navigation/launch_redirect.dart';

void main() {
  final home = appTabs.first.path;
  const elsewhere = [
    AppRoutes.home,
    AppRoutes.welcome,
    AppRoutes.signIn,
    AppRoutes.signedOut,
    AppRoutes.setup,
    AppRoutes.events,
  ];

  String? go(LaunchCheck launch, String location) =>
      launchRedirect(launch: launch, location: location);

  test('No connection sends every place to No connection', () {
    for (final location in [...elsewhere, AppRoutes.updateRequired]) {
      expect(
        go(LaunchCheck.noConnection, location),
        AppRoutes.noConnection,
        reason: location,
      );
    }
    expect(go(LaunchCheck.noConnection, AppRoutes.noConnection), isNull);
  });

  test('Update required sends every place to Update required', () {
    for (final location in [...elsewhere, AppRoutes.noConnection]) {
      expect(
        go(LaunchCheck.updateRequired, location),
        AppRoutes.updateRequired,
        reason: location,
      );
    }
    expect(go(LaunchCheck.updateRequired, AppRoutes.updateRequired), isNull);
  });

  for (final launch in [LaunchCheck.checking, LaunchCheck.clear]) {
    test('${launch.name} sends the launch screens on to the first tab and '
        'leaves the rest', () {
      expect(go(launch, AppRoutes.noConnection), home);
      expect(go(launch, AppRoutes.updateRequired), home);
      for (final location in elsewhere) {
        expect(go(launch, location), isNull, reason: location);
      }
    });
  }

  test('only the two launch screens are launch stops', () {
    expect(isLaunchStop(AppRoutes.noConnection), isTrue);
    expect(isLaunchStop(AppRoutes.updateRequired), isTrue);
    for (final location in elsewhere) {
      expect(isLaunchStop(location), isFalse, reason: location);
    }
  });
}
