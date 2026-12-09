// Between a group's tabs and a one-off's (Sprint 17): inside a one-off a
// group tab's place leads to its Event tab; outside one, a one-off's place
// leads to Home; anything else stays.
import 'package:flutter_test/flutter_test.dart';
import 'package:rounds/core/navigation/app_routes.dart';
import 'package:rounds/core/navigation/one_off_redirect.dart';

void main() {
  test('inside a one-off, a group tab leads to its Event tab', () {
    for (final place in [
      AppRoutes.home,
      AppRoutes.events,
      '${AppRoutes.crew}/invite',
      AppRoutes.money,
    ]) {
      expect(
        oneOffRedirect(inOneOff: true, location: place),
        AppRoutes.oneOffEvent,
        reason: place,
      );
    }
  });

  test('inside a one-off, its own tabs and the forms stay', () {
    for (final place in [
      AppRoutes.oneOffEvent,
      AppRoutes.oneOffSettings,
      AppRoutes.newEvent,
      AppRoutes.join,
    ]) {
      expect(oneOffRedirect(inOneOff: true, location: place), isNull);
    }
  });

  test('outside a one-off, its tabs lead to Home', () {
    expect(
      oneOffRedirect(inOneOff: false, location: AppRoutes.oneOffGuests),
      AppRoutes.home,
    );
    expect(oneOffRedirect(inOneOff: false, location: AppRoutes.events), isNull);
  });
}
