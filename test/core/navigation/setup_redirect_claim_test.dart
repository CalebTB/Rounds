// A guest link waiting to be claimed (Sprint 17): the claim screen once
// there is a profile, and an invite goes first.
import 'package:flutter_test/flutter_test.dart';
import 'package:rounds/core/navigation/app_routes.dart';
import 'package:rounds/core/navigation/setup_redirect.dart';
import 'package:rounds/core/setup/notify_ask.dart';
import 'package:rounds/core/setup/setup_stage.dart';

import 'setup_redirect_test.dart' show everywhere, places;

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
  claimPending: true,
);

void main() {
  const claiming = AppRoutes.guestClaiming;

  test('with a group, every place leads to the claim', () {
    for (final at in everywhere) {
      expect(go(SetupStage.ready, at), claiming, reason: at);
    }
    expect(go(SetupStage.ready, claiming), isNull);
  });

  test('with no group, every place leads to the claim', () {
    for (final at in everywhere) {
      expect(go(SetupStage.needsGroup, at), claiming, reason: at);
    }
  });

  test('a profile comes first, and Allow notifications', () {
    expect(go(SetupStage.needsProfile, '/home'), places.profile);
    expect(
      go(SetupStage.ready, '/home', notify: NotifyAsk.pending),
      places.notify,
    );
  });

  test('an invite waiting goes first', () {
    expect(go(SetupStage.needsGroup, '/home', pending: 'ABCD'), '/joining');
    expect(go(SetupStage.ready, '/events', pending: 'ABCD'), isNull);
  });

  test('once claimed, the claim screen leads home', () {
    expect(
      setupRedirect(
        stage: SetupStage.ready,
        location: claiming,
        places: places,
      ),
      places.home,
    );
  });
}
