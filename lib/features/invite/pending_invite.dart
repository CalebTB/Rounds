import 'dart:async';

import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../core/auth/session_lapse.dart';
import '../../core/setup/setup_gate.dart';
import '../../core/setup/setup_stage.dart';
import 'pending_invite_store.dart';
import 'prefs_pending_invite_store.dart';

/// The code of the invite someone tapped Join on and hasn't got into yet,
/// or null (Sprint 13). The router reads it: with a profile and no group,
/// it sends them to `AppRoutes.inviteJoining`; Your profile shows no step
/// dots and skips Pay links while it is set. Kept on the phone through
/// `PendingInviteStore`, and read from there before the app starts
/// ([pendingInviteAtStartProvider]).
///
/// It is forgotten once the person is set up (in a group), and when they
/// sign out or their session lapses: the next person on this phone didn't
/// tap it.
class PendingInvite extends Notifier<String?> {
  @override
  String? build() {
    ref.listen(setupStageProvider, (_, stage) {
      if (stage == SetupStage.ready) unawaited(clear());
    });
    ref.listen(sessionStateProvider, (before, now) {
      if (before == SessionState.signedIn && now != SessionState.signedIn) {
        unawaited(clear());
      }
    });
    return ref.read(pendingInviteAtStartProvider);
  }

  /// Join was tapped on the invite with [code].
  Future<void> set(String code) async {
    state = code;
    await ref.read(pendingInviteStoreProvider).write(code);
  }

  /// Got in, or the invite turned out expired: forget it. With none, the
  /// phone isn't touched.
  Future<void> clear() async {
    if (state == null) return;
    state = null;
    await ref.read(pendingInviteStoreProvider).clear();
  }
}

final pendingInviteProvider = NotifierProvider<PendingInvite, String?>(
  PendingInvite.new,
);

/// Where the pending invite is kept on the phone. Tests override it.
final pendingInviteStoreProvider = Provider<PendingInviteStore>(
  (ref) => const PrefsPendingInviteStore(),
);

/// The pending invite as the phone had it when the app started, read in
/// `main()` before the first frame, so a cold start from the sign-in
/// email's link still knows it. Null unless `main()` overrides it.
final pendingInviteAtStartProvider = Provider<String?>((ref) => null);
