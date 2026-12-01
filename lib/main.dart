import 'package:firebase_core/firebase_core.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

import 'app.dart';
import 'core/config/app_config.dart';
import 'core/pushes/firebase_push_messages.dart';
import 'core/pushes/push_messages.dart';
import 'core/pushes/push_providers.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  AppConfig.checkSupabaseSettings();
  await Supabase.initialize(
    url: AppConfig.supabaseUrl,
    publishableKey: AppConfig.supabasePublishableKey,
  );
  final pushes = await _startPushes();
  runApp(
    ProviderScope(
      overrides: [
        if (pushes != null) pushMessagesProvider.overrideWithValue(pushes),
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
