import 'package:firebase_core/firebase_core.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

import 'app.dart';
import 'core/appearance/prefs_theme_choice_store.dart';
import 'core/appearance/theme_choice_providers.dart';
import 'core/auth/keychain_secure_values.dart';
import 'core/auth/secure_session_storage.dart';
import 'core/config/app_config.dart';
import 'core/config/supabase_minimum_version_repository.dart';
import 'core/connectivity/connectivity_plus_online_status.dart';
import 'core/launch/launch_providers.dart';
import 'core/launch/package_info_installed_version.dart';
import 'core/launch/version_providers.dart';
import 'core/launch/prefs_launch_seen_store.dart';
import 'core/links/app_links_incoming_links.dart';
import 'core/links/event_links.dart';
import 'core/links/link_providers.dart';
import 'core/pushes/firebase_push_messages.dart';
import 'core/pushes/push_messages.dart';
import 'core/pushes/push_providers.dart';
import 'features/chat/shared_preferences_chat_thread_copies.dart';
import 'core/setup/saved_setup.dart';
import 'features/group_theme/group_theme_memory.dart';
import 'features/group_theme/group_theme_providers.dart';
import 'features/group_theme/prefs_group_theme_memory.dart';
import 'features/groups/groups_providers.dart';
import 'features/groups/shared_preferences_last_group_store.dart';
import 'features/groups/shared_preferences_saved_groups_store.dart';
import 'features/home/saved/shared_preferences_saved_plans_store.dart';
import 'features/home/saved/saved_plans_providers.dart';
import 'features/invite/pending_invite.dart';
import 'features/invite/prefs_pending_invite_store.dart';
import 'features/one_offs/claim/pending_guest_claim.dart';
import 'features/one_offs/claim/prefs_pending_guest_claim_store.dart';
import 'features/whats_new/release_cards.dart';
import 'features/whats_new/seen/prefs_whats_new_seen_store.dart';
import 'features/whats_new/seen/whats_new_seen.dart';
import 'features/whats_new/whats_new_providers.dart';
import 'features/invite/prefs_seen_invite_store.dart';
import 'features/invite/seen_invite.dart';
import 'features/tour/memory/prefs_tour_memory.dart';
import 'features/tour/tour_providers.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  AppConfig.checkSupabaseSettings();
  await Supabase.initialize(
    url: AppConfig.supabaseUrl,
    publishableKey: AppConfig.supabasePublishableKey,
    // The session sits in the Keychain or Keystore, carried over from the
    // preferences on the first start after the update (Sprint 14.5).
    authOptions: FlutterAuthClientOptions(
      localStorage: SecureSessionStorage(
        supabaseUrl: AppConfig.supabaseUrl,
        values: const KeychainSecureValues(),
      ),
    ),
  );
  final pushes = await _startPushes();
  final pendingInvite = await _pendingInvite();
  final pendingGuestClaim = await _pendingGuestClaim();
  final seenInvite = await _seenInvite();
  // Motion 1 plays on the first open only: read before the first frame.
  final firstOpen = await const PrefsLaunchSeenStore().takeFirstOpen();
  // What's new (whats-new-1): the last release shown and the version on
  // the phone, read before the first frame; a new install remembers its
  // own version at once.
  final whatsNew = await readWhatsNewAtStart(
    firstOpen: firstOpen,
    installed: const PackageInfoInstalledVersion(),
    store: const PrefsWhatsNewSeenStore(),
    cardsVersion: currentRelease()?.version,
  );
  // Settings' Appearance choice: read before the first frame, so the app
  // opens in it.
  final themeChoice = await const PrefsThemeChoiceStore().read();
  // What each group wore when the phone last knew (themes-1): read before
  // the first frame, so the app opens in the group's theme.
  final groupThemes = await _groupThemesAtStart();
  // The launch's connection check (Sprint 15): read before the first
  // frame, and a phone that can't say counts as online.
  final onlineAtStart = await ConnectivityPlusOnlineStatus()
      .isOnline()
      .catchError((Object _) => true);
  await const SharedPreferencesChatThreadCopies()
      .dropCleared(DateTime.now().toUtc())
      .catchError((Object _) {});
  final savedPlans = await _savedPlansAtStart();
  runApp(
    ProviderScope(
      overrides: [
        if (pushes != null) pushMessagesProvider.overrideWithValue(pushes),
        incomingLinksProvider.overrideWithValue(AppLinksIncomingLinks()),
        pendingInviteAtStartProvider.overrideWithValue(pendingInvite),
        pendingGuestClaimAtStartProvider.overrideWithValue(pendingGuestClaim),
        seenInviteAtStartProvider.overrideWithValue(seenInvite),
        firstOpenProvider.overrideWithValue(firstOpen),
        // What's new shows once Home has arrived, when due.
        whatsNewOnProvider.overrideWithValue(true),
        whatsNewSeenProvider.overrideWithValue(whatsNew),
        // The tour's offer shows once Home has arrived, when owed; where
        // it stands for each person lives in the phone's preferences.
        tourOfferOnProvider.overrideWithValue(true),
        tourMemoryProvider.overrideWithValue(const PrefsTourMemory()),
        // A real start plays Motion 25 when someone is signed in.
        startUpMotionProvider.overrideWithValue(true),
        themeChoiceAtStartProvider.overrideWithValue(themeChoice),
        // The theme each group's owner picked (themes-1), heard live.
        ...groupThemeOverrides,
        groupThemesAtStartProvider.overrideWithValue(groupThemes),
        // The connection, then the version, before sign-in (Sprint 15).
        onlineAtStartProvider.overrideWithValue(onlineAtStart),
        launchCheckOnProvider.overrideWithValue(true),
        installedVersionProvider.overrideWithValue(
          const PackageInfoInstalledVersion(),
        ),
        minimumVersionRepositoryProvider.overrideWithValue(
          SupabaseMinimumVersionRepository(Supabase.instance.client),
        ),
        savedPlansAtStartProvider.overrideWithValue(savedPlans),
        // Home's saved plans live in the phone's storage (Sprint 15).
        savedPlansStoreProvider.overrideWithValue(
          const SharedPreferencesSavedPlansStore(),
        ),
        // The groups list and the last selected group too (Sprint 16).
        savedGroupsStoreProvider.overrideWithValue(
          const SharedPreferencesSavedGroupsStore(),
        ),
        lastGroupStoreProvider.overrideWithValue(
          const SharedPreferencesLastGroupStore(),
        ),
      ],
      child: const App(),
    ),
  );
}

/// Starts Firebase for pushes when its build-time settings are there
/// (`AppConfig.firebaseOptions`), and returns the push service. Null, so
/// the app runs on `NoPushMessages`, when they aren't, or Firebase won't
/// start: the bell's list still fills from the server.
Future<PushMessages?> _startPushes() async {
  final options = AppConfig.firebaseOptions(defaultTargetPlatform);
  if (options == null) return null;
  try {
    await Firebase.initializeApp(options: options);
    final messages = FirebasePushMessages(
      platform: defaultTargetPlatform == TargetPlatform.iOS
          ? PushPlatform.ios
          : PushPlatform.android,
    );
    await messages.hideOwnBannerWhileOpen();
    return messages;
  } catch (error) {
    debugPrint('Pushes are off: Firebase did not start ($error).');
    return null;
  }
}

/// The invite someone tapped Join on before the app last closed, if any
/// (Sprint 13): read before the first frame, so a cold start from the
/// sign-in email's link still knows where they were going. Null when the
/// phone can't say.
Future<String?> _pendingInvite() async {
  try {
    return await const PrefsPendingInviteStore().read();
  } catch (error) {
    debugPrint('No pending invite: it could not be read ($error).');
    return null;
  }
}

/// The guest link someone opened before the app last closed and hasn't
/// claimed yet, if any (Sprint 17), read before the first frame as the
/// pending invite is. Null when the phone can't say.
Future<EventLinkTap?> _pendingGuestClaim() async {
  try {
    return await const PrefsPendingGuestClaimStore().read();
  } catch (error) {
    debugPrint('No pending guest claim: it could not be read ($error).');
    return null;
  }
}

/// The last live invite link opened on this phone, for Join or start's
/// code field (decision 16). Null when there is none or it can't be read.
Future<String?> _seenInvite() async {
  try {
    return await const PrefsSeenInviteStore().read();
  } catch (error) {
    debugPrint('No seen invite: it could not be read ($error).');
    return null;
  }
}

/// What each of the signed-in person's groups wore when the phone last knew
/// (themes-1). Nothing when it can't be read: the app opens in its own look
/// until the server answers.
Future<KeptGroupThemes> _groupThemesAtStart() async {
  try {
    return await const PrefsGroupThemeMemory().read();
  } catch (error) {
    debugPrint('No group themes: they could not be read ($error).');
    return noKeptGroupThemes;
  }
}

/// Whether Home's plans are saved on this phone for one of the signed-in
/// person's groups (Sprint 15; per group since Sprint 16): offline at
/// start, Home opens on them rather than No connection. False when nobody
/// is signed in or they can't be read.
Future<bool> _savedPlansAtStart() async {
  final personId = Supabase.instance.client.auth.currentUser?.id;
  if (personId == null) return false;
  try {
    const saved = SavedSetup(
      plans: SharedPreferencesSavedPlansStore(),
      groups: SharedPreferencesSavedGroupsStore(),
      lastGroup: SharedPreferencesLastGroupStore(),
    );
    return await saved.statusOf(personId) != null;
  } catch (error) {
    debugPrint('No saved plans: they could not be read ($error).');
    return false;
  }
}
