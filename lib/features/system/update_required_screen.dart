import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../core/config/app_config.dart';
import '../../core/links/link_providers.dart';
import '../../core/links/store_links.dart';
import '../../core/theme/theme.dart';
import '../../core/widgets/widgets.dart';
import '../../l10n/generated/app_localizations.dart';
import 'system_screen_frame.dart';

/// Update required (MvpSysUpdate): this build is below the server's
/// minimum (Sprint 15). It can't be closed: no back button, and back does
/// nothing. Update opens the app's page in the phone's own store; if the
/// phone can't, a problem toast says so with Retry.
class UpdateRequiredScreen extends StatelessWidget {
  const UpdateRequiredScreen({super.key});

  @override
  Widget build(BuildContext context) {
    return const PopScope(
      canPop: false,
      child: Scaffold(
        body: ToastHost(child: SystemScreenFrame(child: _Update())),
      ),
    );
  }
}

/// The state itself, under the toast host so its toast can show.
class _Update extends ConsumerWidget {
  const _Update();

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final c = context.colors;
    final strings = AppLocalizations.of(context);
    return ErrorState.action(
      title: strings.updateRequiredTitle(AppConfig.appName),
      message: strings.updateRequiredMessage,
      actionLabel: strings.updateRequiredButton(AppConfig.appName),
      onAction: () => _openStore(context, ref),
      // The board's mark is 96 across; until a picture-size token exists it
      // takes `avatar-lg` on purpose: Sprint 0's picture-size decision, the
      // one the error and empty states' pictures follow.
      picture: CirclesMark(
        colors: MarkColors.on(c, c.bg),
        size: AppSizes.avatarLg,
      ),
    );
  }

  void _openStore(BuildContext context, WidgetRef ref) {
    final toasts = ToastHost.of(context);
    final failed = AppLocalizations.of(context).updateRequiredOpenFailed;
    final page = storePage(defaultTargetPlatform);
    Future<void> run() async {
      final opened =
          page != null && await ref.read(linkOpenerProvider).open(page);
      if (!opened) toasts.show(AppToastMessage.problem(failed, onRetry: run));
    }

    unawaited(run());
  }
}
