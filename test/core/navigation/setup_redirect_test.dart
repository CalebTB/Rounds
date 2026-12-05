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
  joining: '/joining',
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
  '/joining',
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
  String? pending,
}) => setupRedirect(
  stage: stage,
  location: at,
  places: places,
  notify: notify,
  pendingInvite: pending,
);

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
        '/joining',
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

  group('invites (Sprint 13)', () {
    const link = '/invite/K7M2QX';
    const signedInStages = [
      SetupStage.checking,
      SetupStage.failed,
      SetupStage.needsProfile,
      SetupStage.needsGroup,
      SetupStage.ready,
    ];

    test('with no pending invite, an invite link is left alone at every '
        'stage', () {
      for (final stage in SetupStage.values) {
        for (final notify in NotifyAsk.values) {
          expect(
            go(stage, link, notify: notify),
            isNull,
            reason: '${stage.name}, ${notify.name}',
          );
        }
      }
    });

    test('with a pending invite, no profile still leads to Your profile', () {
      for (final at in [...everywhere, link]) {
        expect(
          go(SetupStage.needsProfile, at, pending: 'K7M2QX'),
          at == '/profile' ? isNull : '/profile',
          reason: at,
        );
      }
    });

    test('with a pending invite and no group, everywhere leads to the '
        'joining place, Your profile and Pay links too', () {
      for (final notify in NotifyAsk.values) {
        for (final at in [...everywhere, link]) {
          expect(
            go(SetupStage.needsGroup, at, notify: notify, pending: 'K7M2QX'),
            at == '/joining' ? isNull : '/joining',
            reason: '$at, ${notify.name}',
          );
        }
      }
    });

    test('with no pending invite and no group, the joining place leads to '
        'Join or start', () {
      expect(go(SetupStage.needsGroup, '/joining'), '/join');
    });

    test('with a pending invite, an invite link waits as other places do', () {
      expect(go(SetupStage.checking, link, pending: 'K7M2QX'), '/setup');
      expect(go(SetupStage.failed, link, pending: 'K7M2QX'), '/setup');
    });

    test('in a group, the joining place goes on as the other setup places', () {
      expect(go(SetupStage.ready, '/joining'), '/home');
      expect(
        go(SetupStage.ready, '/joining', notify: NotifyAsk.pending),
        '/notify',
      );
      expect(go(SetupStage.ready, '/joining', notify: NotifyAsk.unknown), null);
    });

    test('signed out is left to authRedirect; signed in with no pending '
        'invite, nobody stays at the joining place', () {
      expect(go(SetupStage.signedOut, '/joining', pending: 'K7M2QX'), isNull);
      for (final stage in signedInStages) {
        expect(go(stage, '/joining'), isNotNull, reason: stage.name);
      }
    });
  });
}
