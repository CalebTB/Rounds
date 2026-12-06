import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../core/config/app_config.dart';
import '../../core/launch/launch_check_notifier.dart';
import '../../core/launch/launch_retrying.dart';
import '../../core/widgets/widgets.dart';
import '../../l10n/generated/app_localizations.dart';
import 'system_screen_frame.dart';

/// No connection (MvpSysOffline): the app started offline with no plans
/// saved on the phone (Sprint 15). Try again asks the phone again and,
/// online, checks the version; the router then moves on.
class NoConnectionScreen extends ConsumerWidget {
  const NoConnectionScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final strings = AppLocalizations.of(context);
    return Scaffold(
      body: SystemScreenFrame(
        child: ErrorState(
          title: strings.noConnectionTitle,
          message: strings.noConnectionMessage(AppConfig.appName),
          retrying: ref.watch(launchRetryingProvider),
          onRetry: () => ref.read(launchCheckProvider.notifier).retry(),
        ),
      ),
    );
  }
}
