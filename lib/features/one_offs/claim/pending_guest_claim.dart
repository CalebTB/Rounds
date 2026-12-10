import 'dart:async';

import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/auth/session_lapse.dart';
import '../../../core/links/event_links.dart';
import 'pending_guest_claim_store.dart';
import 'prefs_pending_guest_claim_store.dart';

/// The guest link with a token someone opened in the app and hasn't
/// claimed yet, or null (Sprint 17). The router reads it: once signed in
/// with a profile, it sends them to `AppRoutes.guestClaiming`, where the
/// claim is made and "You're in" shows. Kept on the phone through
/// `PendingGuestClaimStore`, and read from there before the app starts
/// ([pendingGuestClaimAtStartProvider]), as a pending invite is.
///
/// It is forgotten once "You're in" is left for the event, when the link
/// turns out bad, and when the person signs out or their session lapses:
/// the next person on this phone didn't open it.
class PendingGuestClaim extends Notifier<EventLinkTap?> {
  @override
  EventLinkTap? build() {
    ref.listen(sessionStateProvider, (before, now) {
      if (before == SessionState.signedIn && now != SessionState.signedIn) {
        unawaited(clear());
      }
    });
    return ref.read(pendingGuestClaimAtStartProvider);
  }

  /// The link with [code] and [token] was opened.
  Future<void> set(String code, String token) async {
    state = (code: code, token: token);
    await ref.read(pendingGuestClaimStoreProvider).write(code, token);
  }

  /// Claimed, or the link turned out bad: forget it. With none, the phone
  /// isn't touched.
  Future<void> clear() async {
    if (state == null) return;
    state = null;
    await ref.read(pendingGuestClaimStoreProvider).clear();
  }
}

final pendingGuestClaimProvider =
    NotifierProvider<PendingGuestClaim, EventLinkTap?>(PendingGuestClaim.new);

/// Where the pending guest claim is kept on the phone. Tests override it.
final pendingGuestClaimStoreProvider = Provider<PendingGuestClaimStore>(
  (ref) => const PrefsPendingGuestClaimStore(),
);

/// The pending guest claim as the phone had it when the app started, read
/// in `main()` before the first frame. Null unless `main()` overrides it.
final pendingGuestClaimAtStartProvider = Provider<EventLinkTap?>((ref) => null);
