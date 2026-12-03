import 'dart:async';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../core/connectivity/connectivity_providers.dart';
import '../../core/widgets/widgets.dart';
import '../../l10n/generated/app_localizations.dart';
import 'calendar_feed_controller.dart';

/// The Friends' birthdays row of What's in it (MvpCalFeed): "Friends'
/// birthdays" over "One all-day entry each.", with its switch.
///
/// The switch saves at once and shows the change before the server
/// answers; when it can't be saved it goes back, and a problem toast says
/// so, with Retry. Offline it is off, as every change is (Sprint 10).
class CalendarFeedBirthdaysRow extends ConsumerWidget {
  const CalendarFeedBirthdaysRow({super.key, required this.birthdays});

  final bool birthdays;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final strings = AppLocalizations.of(context);
    final online = ref.watch(isOnlineProvider).value ?? true;
    return AppListRow(
      kind: AppListRowKind.setting,
      title: strings.calendarFeedBirthdays,
      subtitle: strings.calendarFeedBirthdaysDetail,
      trailing: AppSwitch(
        value: birthdays,
        semanticLabel: strings.calendarFeedBirthdays,
        onChanged: online
            ? (value) => unawaited(_save(context, ref, value))
            : null,
      ),
    );
  }

  static Future<void> _save(
    BuildContext context,
    WidgetRef ref,
    bool value,
  ) async {
    final controller = ref.read(calendarFeedProvider.notifier);
    final toasts = ToastHost.of(context);
    final strings = AppLocalizations.of(context);
    Future<void> attempt() async {
      if (await controller.setBirthdays(value)) return;
      toasts.show(
        AppToastMessage.problem(
          strings.calendarFeedBirthdaysFailed,
          onRetry: () => unawaited(attempt()),
        ),
      );
    }

    await attempt();
  }
}
