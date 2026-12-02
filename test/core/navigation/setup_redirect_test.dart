import 'package:flutter_test/flutter_test.dart';
import 'package:rounds/core/navigation/setup_redirect.dart';
import 'package:rounds/core/setup/notify_ask.dart';
import 'package:rounds/core/setup/setup_stage.dart';

const places = SetupPlaces(
  waiting: '/setup',
  profile: '/profile',
  join: '/join',
  payLinks: '/profile/pay-links',
  joinAfterProfile: '/profile/pay-links/join',
  notify: '/notify',
  home: '/home',
);

/// Every place a signed-in person can be: the setup places, Allow
/// notifications, the tabs, a screen pushed in a tab, and the stand-in's
/// list.
const everywhere = [
  '/setup',
  '/profile',
  '/join',
  '/profile/pay-links',
  '/profile/pay-links/join',
  '/notify',
  '/home',
  '/events',
  '/crew',
  '/crew/invite',
  '/home/event/e1',
];

String? go(
  SetupStage stage,
  String at, {
  NotifyAsk notify = NotifyAsk.settled,
}) => setupRedirect(stage: stage, location: at, places: places, notify: notify);

void main() {
  test('signed out is left to authRedirect', () {
    for (final at in [...everywhere, '/sign-in-as']) {
      expect(go(SetupStage.signedOut, at), isNull, reason: at);
    }
  });

  for (final stage in [SetupStage.checking, SetupStage.failed]) {
    test('${stage.name}: everywhere leads to the waiting place', () {
      for (final notify in NotifyAsk.values) {
        for (final at in everywhere) {
          expect(
            go(stage, at, notify: notify),
            at == '/setup' ? isNull : '/setup',
            reason: '$at, ${notify.name}',
          );
        }
      }
    });
  }

  test('no profile: everywhere leads to Your profile, Allow notifications '
      'included', () {
    for (final notify in NotifyAsk.values) {
      for (final at in everywhere) {
        expect(
          go(SetupStage.needsProfile, at, notify: notify),
          at == '/profile' ? isNull : '/profile',
          reason: '$at, ${notify.name}',
        );
      }
    }
  });

  test('a profile but no group: Join or start, with Pay links and Your '
      'profile allowed under it; Allow notifications is out of reach', () {
    for (final notify in NotifyAsk.values) {
      for (final at in everywhere) {
        final stays = {
          '/join',
          '/profile/pay-links/join',
          '/profile/pay-links',
          '/profile',
        }.contains(at);
        expect(
          go(SetupStage.needsGroup, at, notify: notify),
          stays ? isNull : '/join',
          reason: '$at, ${notify.name}',
        );
      }
    }
  });

  test('in a group, Allow notifications answered or nothing to ask: every '
      'setup place leads home, Allow notifications too, the tabs stay', () {
    for (final at in everywhere) {
      final inSetup = {
        '/setup',
        '/profile',
        '/join',
        '/profile/pay-links',
        '/profile/pay-links/join',
        '/notify',
      }.contains(at);
      expect(go(SetupStage.ready, at), inSetup ? '/home' : isNull, reason: at);
    }
  });

  test('in a group with Allow notifications still to show: everywhere '
      'leads to it', () {
    for (final at in everywhere) {
      expect(
        go(SetupStage.ready, at, notify: NotifyAsk.pending),
        at == '/notify' ? isNull : '/notify',
        reason: at,
      );
    }
  });

  test('in a group while Allow notifications is still being found out: '
      'everyone stays where they are', () {
    for (final at in everywhere) {
      expect(
        go(SetupStage.ready, at, notify: NotifyAsk.unknown),
        isNull,
        reason: at,
      );
    }
  });
}
