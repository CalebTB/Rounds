import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../core/auth/account_button.dart';
import '../../core/navigation/app_routes.dart';
import '../../core/navigation/tab_scroll.dart';
import '../../core/widgets/widgets.dart';
import '../../l10n/generated/app_localizations.dart';

/// The Home tab. Empty until Sprint 1 adds the new-group steps.
class HomeScreen extends ConsumerWidget {
  const HomeScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final strings = AppLocalizations.of(context);
    return AppScreen(
      topBar: AppTopBar.home(actions: const [AccountButton()]),
      body: AppCenteredBody(
        controller: ref.watch(tabScrollProvider(AppRoutes.home)),
        header: AppLargeTitle(strings.tabHome),
        child: EmptyState(
          title: strings.homeEmptyTitle,
          message: strings.homeEmptyMessage,
        ),
      ),
    );
  }
}
