import 'package:firebase_core/firebase_core.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

import 'app.dart';
import 'core/config/app_config.dart';
import 'core/launch/launch_providers.dart';
import 'core/launch/prefs_launch_seen_store.dart';
import 'core/links/app_links_incoming_links.dart';
import 'core/links/link_providers.dart';
import 'core/pushes/firebase_push_messages.dart';
import 'core/pushes/push_messages.dart';
import 'core/pushes/push_providers.dart';
import 'features/invite/pending_invite.dart';
import 'features/invite/prefs_pending_invite_store.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  AppConfig.checkSupabaseSettings();
  await Supabase.initialize(
    url: AppConfig.supabaseUrl,
    publishableKey: AppConfig.supabasePublishableKey,
  );
  final pushes = await _startPushes();
  final pendingInvite = await _pendingInvite();
  // Motion 1 plays on the first open only: read before the first frame.
  final firstOpen = await const PrefsLaunchSeenStore().takeFirstOpen();
  runApp(
    ProviderScope(
      overrides: [
        if (pushes != null) pushMessagesProvider.overrideWithValue(pushes),
        incomingLinksProvider.overrideWithValue(AppLinksIncomingLinks()),
        pendingInviteAtStartProvider.overrideWithValue(pendingInvite),
        firstOpenProvider.overrideWithValue(firstOpen),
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
