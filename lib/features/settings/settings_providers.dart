import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

import '../../core/config/app_config.dart';
import 'account_repository.dart';
import 'help_mail.dart';
import 'supabase_account_repository.dart';
import 'supabase_settings_repository.dart';
import 'settings_repository.dart';

/// The signed-in person's notification choices on the server.
final settingsRepositoryProvider = Provider<SettingsRepository>(
  (ref) => SupabaseSettingsRepository(Supabase.instance.client),
);

/// The signed-in person's account on the server.
final accountRepositoryProvider = Provider<AccountRepository>(
  (ref) => SupabaseAccountRepository(Supabase.instance.client),
);

/// The phone's own mail app, for Help and contact.
final helpMailProvider = Provider<HelpMail>(
  (ref) => const UrlLauncherHelpMail(),
);

/// Where Help and contact and Terms and privacy go: the app config's
/// address and page. Each row is hidden while its value is empty (Sprint
/// 11, decisions 1 and 8). Tests put others in their place.
final settingsLinksProvider = Provider<({String helpEmail, Uri? termsPage})>(
  (ref) => (helpEmail: AppConfig.helpEmail, termsPage: AppConfig.termsPage),
);
