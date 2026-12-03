import 'dart:async';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../core/calendar/calendar_providers.dart';
import '../../core/links/link_providers.dart';
import '../../core/theme/theme.dart';
import '../../core/widgets/widgets.dart';
import '../../l10n/generated/app_localizations.dart';
import 'calendar_feed_link.dart';

/// Calendar feed's two ways in (MvpCalFeed), `space-2` apart: the plum Add
/// to Apple Calendar, which hands the phone the `webcal://` link for its
/// own subscribe prompt, over the `fill` Add to Google Calendar, which
/// opens Google's add-from-link page in the browser. Each has the
/// calendar icon.
///
/// `space-3` under them, a `footnote` caption in `text-muted`, inset
/// `space-4` as the board's foot caption is, says Google can take
/// up to a day to show changes (the build notes; no board draws it). When
/// the phone can't open either, a problem toast says so, and Retry tries
/// again.
class CalendarFeedAddButtons extends ConsumerWidget {
  const CalendarFeedAddButtons({super.key, required this.link});

  final CalendarFeedLink link;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final strings = AppLocalizations.of(context);
    final subscriber = ref.watch(calendarSubscriberProvider);
    final links = ref.watch(linkOpenerProvider);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      mainAxisSize: MainAxisSize.min,
      spacing: AppSpacing.space3,
      children: [
        Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          mainAxisSize: MainAxisSize.min,
          spacing: AppSpacing.space2,
          children: [
            AppButton(
              label: strings.calendarFeedAddApple,
              icon: AppIcons.calendar,
              onPressed: () => unawaited(
                _open(context, () => subscriber.subscribe(link.webcal)),
              ),
            ),
            AppButton(
              label: strings.calendarFeedAddGoogle,
              icon: AppIcons.calendar,
              tone: AppButtonTone.secondary,
              onPressed: () =>
                  unawaited(_open(context, () => links.open(link.google))),
            ),
          ],
        ),
        Padding(
          padding: const EdgeInsets.symmetric(horizontal: AppSpacing.space4),
          child: Text(
            strings.calendarFeedGoogleDelay,
            style: AppTextStyles.footnote.copyWith(
              color: context.colors.textMuted,
            ),
          ),
        ),
      ],
    );
  }

  /// Opens what [open] opens, and says so when the phone couldn't.
  static Future<void> _open(
    BuildContext context,
    Future<bool> Function() open,
  ) async {
    final toasts = ToastHost.of(context);
    final strings = AppLocalizations.of(context);
    Future<void> attempt() async {
      if (await open()) return;
      toasts.show(
        AppToastMessage.problem(
          strings.calendarFeedOpenFailed,
          onRetry: () => unawaited(attempt()),
        ),
      );
    }

    await attempt();
  }
}
