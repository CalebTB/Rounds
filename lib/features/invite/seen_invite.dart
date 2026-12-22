import 'dart:async';

import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../core/auth/session_lapse.dart';
import '../../core/setup/setup_gate.dart';
import '../../core/setup/setup_stage.dart';
import 'pending_invite_store.dart';
import 'prefs_seen_invite_store.dart';

/// The code of the last live invite link opened on this phone, or null
/// (Sprint 13, decision 16). Join or start a group starts its code field
/// with it, for someone who opened a link but signed up another way
/// instead of tapping Join. Unlike `PendingInvite`, it joins nothing by
/// itself.
///
/// Remembered when an invite link shows a live invite; forgotten when one
/// shows it expired, once the person is in a group, and when they sign out
/// or their session lapses, as `PendingInvite` is: whoever signs up next
/// on this phone didn't open it. A link opened while nobody is signed in
/// is still there for whoever signs up next (decision 16). The router
/// keeps it listening (`routeGateProvider`).
class SeenInvite extends Notifier<String?> {
  @override
  String? build() {
    ref.listen(setupStageProvider, (_, stage) {
      if (stage == SetupStage.ready) unawaited(forget());
    });
    ref.listen(sessionStateProvider, (before, now) {
      if (before == SessionState.signedIn && now != SessionState.signedIn) {
        unawaited(forget());
      }
    });
    return ref.read(seenInviteAtStartProvider);
  }

  /// An invite link showed the live invite with [code].
  Future<void> remember(String code) async {
    if (state == code) return;
    state = code;
    await _keep((store) => store.write(code));
  }

  /// Joined a group, or the invite turned out expired.
  Future<void> forget() async {
    if (state == null) return;
    state = null;
    await _keep((store) => store.clear());
  }

  /// Writes through to the phone. Only a convenience rests on it, a code
  /// filled in for the person, so a phone that won't keep it (or a test
  /// without the phone's preferences) leaves the field to be typed, rather
  /// than failing what the person was doing.
  Future<void> _keep(Future<void> Function(PendingInviteStore) write) async {
    try {
      await write(ref.read(seenInviteStoreProvider));
    } on Exception {
      // Kept in memory for this run; the next start begins without it.
    }
  }
}

final seenInviteProvider = NotifierProvider<SeenInvite, String?>(
  SeenInvite.new,
);

/// Where the seen invite is kept on the phone. Tests override it.
final seenInviteStoreProvider = Provider<PendingInviteStore>(
  (ref) => const PrefsSeenInviteStore(),
);

/// The seen invite as the phone had it when the app started, read in
/// `main()` before the first frame. Null unless `main()` overrides it.
final seenInviteAtStartProvider = Provider<String?>((ref) => null);
