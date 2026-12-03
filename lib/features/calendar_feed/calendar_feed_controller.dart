import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../core/state/no_retry.dart';
import '../../core/theme/theme.dart';
import 'calendar_feed.dart';
import 'calendar_feed_providers.dart';

/// Your calendar feed while Calendar feed shows: read when it opens, and
/// changed here, so the switch and a new link show at once.
final calendarFeedProvider =
    AsyncNotifierProvider.autoDispose<CalendarFeedController, CalendarFeed>(
      CalendarFeedController.new,
      retry: noAutomaticRetry,
    );

class CalendarFeedController extends AsyncNotifier<CalendarFeed> {
  @override
  Future<CalendarFeed> build() =>
      ref.read(calendarFeedRepositoryProvider).myFeed();

  /// Puts friends' birthdays in or out, showing it at once. Completes true
  /// once saved; false when it couldn't be, and then the switch goes back,
  /// unless it was changed again since.
  Future<bool> setBirthdays(bool birthdays) async {
    final feed = state.value;
    if (feed == null) return false;
    state = AsyncData(feed.copyWith(birthdays: birthdays));
    try {
      await ref
          .read(calendarFeedRepositoryProvider)
          .setBirthdays(birthdays)
          .timeout(LoadingTiming.giveUpAfter);
      return true;
    } catch (_) {
      if (!ref.mounted) return false;
      final now = state.value;
      if (now != null && now.birthdays == birthdays) {
        state = AsyncData(now.copyWith(birthdays: !birthdays));
      }
      return false;
    }
  }

  /// Makes a new private link and shows it. Completes true once made;
  /// false when it couldn't be, or ran past `LoadingTiming.giveUpAfter`,
  /// and then the old link is still the one shown.
  Future<bool> replaceLink() async {
    if (state.value == null) return false;
    try {
      final token = await ref
          .read(calendarFeedRepositoryProvider)
          .replaceLink()
          .timeout(LoadingTiming.giveUpAfter);
      if (!ref.mounted) return false;
      final feed = state.value;
      if (feed != null) state = AsyncData(feed.copyWith(token: token));
      return true;
    } catch (_) {
      return false;
    }
  }
}
