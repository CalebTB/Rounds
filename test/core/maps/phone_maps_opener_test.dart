// The phone's maps apps through url_launcher (decision 7): on iPhone,
// Apple Maps always and Google Maps and Waze when the phone has them, each
// opened at its own address; on Android, the phone's own chooser through a
// geo: address.
import 'package:flutter/foundation.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:rounds/core/maps/maps_app.dart';
import 'package:rounds/core/maps/phone_maps_opener.dart';

const address = '214 Maple Street, Springfield';

void main() {
  group('on iPhone', () {
    test('Apple Maps alone when the phone has neither of the others', () async {
      final asked = <Uri>[];
      final maps = PhoneMapsOpener(
        platform: TargetPlatform.iOS,
        canLaunch: (uri) async {
          asked.add(uri);
          return false;
        },
        launch: (_) async => true,
      );
      expect(maps.hasSystemChooser, isFalse);
      expect(await maps.installedApps(), [MapsApp.appleMaps]);
      expect(asked, [Uri.parse('comgooglemaps://'), Uri.parse('waze://')]);
    });

    test('Google Maps and Waze when found, in that order', () async {
      final maps = PhoneMapsOpener(
        platform: TargetPlatform.iOS,
        canLaunch: (_) async => true,
        launch: (_) async => true,
      );
      expect(await maps.installedApps(), MapsApp.values);
    });

    test('Waze found and Google Maps not', () async {
      final maps = PhoneMapsOpener(
        platform: TargetPlatform.iOS,
        canLaunch: (uri) async => uri.scheme == 'waze',
        launch: (_) async => true,
      );
      expect(await maps.installedApps(), [MapsApp.appleMaps, MapsApp.waze]);
    });

    test('asking that fails counts as not installed', () async {
      final maps = PhoneMapsOpener(
        platform: TargetPlatform.iOS,
        canLaunch: (_) async => throw Exception('no'),
        launch: (_) async => true,
      );
      expect(await maps.installedApps(), [MapsApp.appleMaps]);
    });

    test(
      'each app opens at its own address, the place or directions',
      () async {
        final opened = <Uri>[];
        final maps = PhoneMapsOpener(
          platform: TargetPlatform.iOS,
          canLaunch: (_) async => true,
          launch: (uri) async {
            opened.add(uri);
            return true;
          },
        );
        for (final app in MapsApp.values) {
          expect(await maps.openIn(app, address, directions: false), isTrue);
          expect(await maps.openIn(app, address, directions: true), isTrue);
        }
        const q = '214%20Maple%20Street%2C%20Springfield';
        expect(opened, [
          Uri.parse('https://maps.apple.com/?q=$q'),
          Uri.parse('https://maps.apple.com/?daddr=$q'),
          Uri.parse('comgooglemaps://?q=$q'),
          Uri.parse('comgooglemaps://?daddr=$q'),
          Uri.parse('waze://?q=$q'),
          Uri.parse('waze://?q=$q&navigate=yes'),
        ]);
      },
    );

    test('an app that refuses, or throws, says it didn\'t open', () async {
      final refuses = PhoneMapsOpener(
        platform: TargetPlatform.iOS,
        launch: (_) async => false,
      );
      final throws = PhoneMapsOpener(
        platform: TargetPlatform.iOS,
        launch: (_) async => throw Exception('no'),
      );
      expect(
        await refuses.openIn(MapsApp.appleMaps, address, directions: false),
        isFalse,
      );
      expect(
        await throws.openIn(MapsApp.appleMaps, address, directions: false),
        isFalse,
      );
    });
  });

  group('on Android', () {
    test('the phone\'s own chooser, with a geo: address', () async {
      final opened = <Uri>[];
      final maps = PhoneMapsOpener(
        platform: TargetPlatform.android,
        launch: (uri) async {
          opened.add(uri);
          return true;
        },
      );
      expect(maps.hasSystemChooser, isTrue);
      expect(await maps.installedApps(), isEmpty);
      expect(await maps.openInChooser(address), isTrue);
      expect(opened, [
        Uri.parse('geo:0,0?q=214%20Maple%20Street%2C%20Springfield'),
      ]);
    });

    test('no maps app at all: it says it didn\'t open', () async {
      final maps = PhoneMapsOpener(
        platform: TargetPlatform.android,
        launch: (_) async => false,
      );
      expect(await maps.openInChooser(address), isFalse);
    });
  });
}
