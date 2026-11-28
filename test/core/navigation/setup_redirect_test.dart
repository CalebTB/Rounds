import 'package:flutter_test/flutter_test.dart';
import 'package:rounds/core/navigation/setup_redirect.dart';
import 'package:rounds/core/setup/setup_stage.dart';

const places = SetupPlaces(
  waiting: '/setup',
  profile: '/profile',
  join: '/join',
  joinAfterProfile: '/profile/join',
  home: '/home',
);

/// Every place a signed-in person can be: the setup places, the tabs, a
/// screen pushed in a tab, and the stand-in's list.
const everywhere = [
  '/setup',
  '/profile',
  '/join',
  '/profile/join',
  '/home',
  '/events',
  '/crew',
  '/crew/invite',
];

String? go(SetupStage stage, String at) =>
    setupRedirect(stage: stage, location: at, places: places);

void main() {
  test('signed out is left to authRedirect', () {
    for (final at in [...everywhere, '/sign-in-as']) {
      expect(go(SetupStage.signedOut, at), isNull, reason: at);
    }
  });

  for (final stage in [SetupStage.checking, SetupStage.failed]) {
    test('${stage.name}: everywhere leads to the waiting place', () {
      for (final at in everywhere) {
        expect(go(stage, at), at == '/setup' ? isNull : '/setup', reason: at);
      }
    });
  }

  test('no profile: everywhere leads to Your profile', () {
    for (final at in everywhere) {
      expect(
        go(SetupStage.needsProfile, at),
        at == '/profile' ? isNull : '/profile',
        reason: at,
      );
    }
  });

  test('a profile but no group: Join or start, with Your profile allowed '
      'under it', () {
    for (final at in everywhere) {
      final stays = {'/join', '/profile/join', '/profile'}.contains(at);
      expect(
        go(SetupStage.needsGroup, at),
        stays ? isNull : '/join',
        reason: at,
      );
    }
  });

  test('in a group: every setup place leads home, the tabs stay', () {
    for (final at in everywhere) {
      final inSetup = {
        '/setup',
        '/profile',
        '/join',
        '/profile/join',
      }.contains(at);
      expect(go(SetupStage.ready, at), inSetup ? '/home' : isNull, reason: at);
    }
  });
}
