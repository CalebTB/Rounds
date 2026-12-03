import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import '../../core/widgets/widgets.dart';
import '../../l10n/generated/app_localizations.dart';
import 'calendar_feed_controller.dart';
import 'calendar_feed_skeleton.dart';
import 'calendar_feed_view.dart';

/// Calendar feed (MvpCalFeed, MvpCalFeedNew): your private link with Copy,
/// Add to Apple Calendar and Add to Google Calendar, what's in the feed
/// with the friends' birthdays switch, and Make a new link. Pushed from
/// Settings inside the tab it was opened from (`AppRoutes.calendarFeedOn`),
/// keeping the tab bar, with back to Settings.
///
/// The feed is read each time the screen opens. The first load shows the
/// skeleton after the quiet wait, and a failed one the error state with
/// Try again (`LoadView`). Pull down to refresh.
class CalendarFeedScreen extends ConsumerWidget {
  const CalendarFeedScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final strings = AppLocalizations.of(context);
    final feed = ref.watch(calendarFeedProvider);
    final failed = feed.hasError && !feed.hasValue;
    return AppScreen(
      topBar: AppTopBar.pushed(
        parentTitle: strings.calendarFeedBack,
        onBack: () => context.pop(),
      ),
      body: LoadView(
        hasContent: feed.hasValue,
        failed: failed,
        working: feed.isLoading,
        onRefresh: () => ref.refresh(calendarFeedProvider.future),
        content: (context) => CalendarFeedView(feed: feed.requireValue),
        loading: (context) => const CalendarFeedSkeleton(),
        failure: (context, {required onRetry, required retrying}) =>
            AppCenteredBody(
              child: ErrorState(
                title: strings.calendarFeedLoadFailedTitle,
                message: strings.calendarFeedLoadFailedMessage,
                retrying: retrying,
                onRetry: onRetry,
              ),
            ),
        onRetry: () => ref.invalidate(calendarFeedProvider),
      ),
    );
  }
}
