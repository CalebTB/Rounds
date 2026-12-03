import 'calendar_feed.dart';

/// The signed-in person's calendar feed. Only this knows the server
/// functions behind it.
///
/// Every method throws a `CalendarFeedFailure` (`calendar_feed_failure.dart`),
/// refused or unreachable, read from the server's code alone.
abstract interface class CalendarFeedRepository {
  /// Your feed: its token, made the first time it is asked for, and
  /// whether friends' birthdays are in it.
  Future<CalendarFeed> myFeed();

  /// Puts friends' birthdays in the feed, or takes them out.
  Future<void> setBirthdays(bool birthdays);

  /// Makes a new private link and returns its token. The old link stops
  /// working at once.
  Future<String> replaceLink();
}
