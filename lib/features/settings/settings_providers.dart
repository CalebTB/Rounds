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

/// Where Help and contact, Privacy policy and Terms go.
typedef SettingsLinks = ({String helpEmail, Uri? privacyPage, Uri? termsPage});

/// Settings' links: the app config's address and pages. Each row is
/// hidden while its value is empty (Sprint 11, decisions 1 and 8; Sprint
/// 17.6 for Privacy policy). Tests put others in their place.
final settingsLinksProvider = Provider<SettingsLinks>(
  (ref) => (
    helpEmail: AppConfig.helpEmail,
    privacyPage: AppConfig.privacyPage,
    termsPage: AppConfig.termsPage,
  ),
);
