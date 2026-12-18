import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../core/auth/auth_providers.dart';
import '../../core/auth/auth_service.dart';
import '../../core/pushes/device_registration.dart';
import '../../core/theme/timing.dart';
import '../chat/chat_outbox.dart';
import '../chat/chat_providers.dart';
import '../chat/chat_thread_copies.dart';
import '../home/saved/saved_plans_providers.dart';
import '../groups/groups_providers.dart';
import '../groups/saved_groups_store.dart';
import '../home/saved/saved_plans_store.dart';
import '../pay_links/pay_links_ask_store.dart';
import '../pay_links/pay_links_providers.dart';
import '../tour/tour_memory.dart';
import '../tour/tour_providers.dart';

/// Signs the person out of this phone, Settings' Sign out and the end of
/// Delete account: first what the phone keeps for them goes, then the
/// sign-out itself. The router then shows Welcome, or "Sign in as" in a
/// development build.
///
/// The clean-up: this phone's push token comes off the person, so the next
/// one signed in here gets none of their pushes (`DeviceRegistration
/// .forget`, which gives up after the loading wait); their messages
/// waiting to send, their saved chats, Home's saved plans (Sprint 15),
/// whether the pay links sheet asked them, and where the tour's offer
/// stands for them (tour-1, Builds 1) are forgotten. A step that fails is
/// let go: it never stops the sign-out.
class SignOutFlow {
  SignOutFlow({
    required AuthService auth,
    required DeviceRegistration devices,
    required ChatOutbox outbox,
    required ChatThreadCopies chatCopies,
    required SavedPlansStore savedPlans,
    required SavedGroupsStore savedGroups,
    required PayLinksAskStore payLinksAsk,
    required TourMemory tour,
  }) : _auth = auth,
       _devices = devices,
       _outbox = outbox,
       _chatCopies = chatCopies,
       _savedPlans = savedPlans,
       _savedGroups = savedGroups,
       _payLinksAsk = payLinksAsk,
       _tour = tour;

  final AuthService _auth;
  final DeviceRegistration _devices;
  final ChatOutbox _outbox;
  final ChatThreadCopies _chatCopies;
  final SavedPlansStore _savedPlans;
  final SavedGroupsStore _savedGroups;
  final PayLinksAskStore _payLinksAsk;
  final TourMemory _tour;

  /// Cleans up, then signs out. With [forgetDevice] false the token is
  /// left, as after Delete account, whose server function took it already.
  /// Throws only when the sign-out itself fails, so the screen can say so
  /// and try again.
  Future<void> run({bool forgetDevice = true}) async {
    final personId = _auth.current?.id;
    if (forgetDevice) await _devices.forget();
    if (personId != null) {
      await _letGo(() => _clearOutbox(personId));
      await _letGo(() => _chatCopies.clear(personId));
      await _letGo(() => _savedPlans.clear(personId));
      await _letGo(() => _savedGroups.clear(personId));
      await _letGo(() => _payLinksAsk.forget(personId));
      await _letGo(() => _tour.forget(personId));
    }
    await _auth.signOut();
  }

  /// Removes [personId]'s waiting messages, and only theirs: another
  /// person signed in on this phone keeps their own.
  Future<void> _clearOutbox(String personId) async {
    for (final entry in await _outbox.all()) {
      if (entry.authorId == personId) await _outbox.remove(entry.clientId);
    }
  }

  /// Runs [step], giving up on it after the loading wait: a store that
  /// fails or never answers doesn't keep anyone signed in.
  static Future<void> _letGo(Future<void> Function() step) async {
    try {
      await step().timeout(LoadingTiming.giveUpAfter);
    } catch (_) {
      // Signing out goes on.
    }
  }
}

/// Settings' one [SignOutFlow].
final signOutFlowProvider = Provider<SignOutFlow>(
  (ref) => SignOutFlow(
    auth: ref.watch(authServiceProvider),
    devices: ref.watch(deviceRegistrationProvider),
    outbox: ref.watch(chatOutboxProvider),
    chatCopies: ref.watch(chatThreadCopiesProvider),
    savedPlans: ref.watch(savedPlansStoreProvider),
    savedGroups: ref.watch(savedGroupsStoreProvider),
    payLinksAsk: ref.watch(payLinksAskStoreProvider),
    tour: ref.watch(tourMemoryProvider),
  ),
);
