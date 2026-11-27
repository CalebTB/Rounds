import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../core/auth/account_button.dart';
import '../../core/navigation/app_routes.dart';
import '../../core/navigation/tab_scroll.dart';
import '../../core/widgets/widgets.dart';
import '../../l10n/generated/app_localizations.dart';

/// The Events tab. Empty until Sprint 2 adds the upcoming list.
class EventsScreen extends ConsumerWidget {
  const EventsScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final strings = AppLocalizations.of(context);
    return AppScreen(
      topBar: AppTopBar.tabRoot(
        title: strings.tabEvents,
        actions: const [AccountButton()],
      ),
      body: AppCenteredBody(
        controller: ref.watch(tabScrollProvider(AppRoutes.events)),
        child: EmptyState(
          title: strings.eventsEmptyTitle,
          message: strings.eventsEmptyMessage,
        ),
      ),
    );
  }
}
