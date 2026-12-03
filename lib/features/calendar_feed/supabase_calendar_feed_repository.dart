import 'package:supabase_flutter/supabase_flutter.dart';

import 'calendar_feed.dart';
import 'calendar_feed_failure.dart';
import 'calendar_feed_repository.dart';

/// Your calendar feed through the server functions `my_calendar_feed`,
/// `set_calendar_birthdays` and `replace_calendar_link`, which act only
/// on the caller's own feed. Every request's error is read by its SQLSTATE
/// alone (`calendarFeedProblemForCode`).
class SupabaseCalendarFeedRepository implements CalendarFeedRepository {
  SupabaseCalendarFeedRepository(this._client);

  final SupabaseClient _client;

  @override
  Future<CalendarFeed> myFeed() => _call(() async {
    final rows = await _client.rpc<List<dynamic>>('my_calendar_feed');
    final row = rows.single as Map<String, dynamic>;
    return CalendarFeed(
      token: row['token'] as String,
      birthdays: row['birthdays'] as bool,
    );
  });

  @override
  Future<void> setBirthdays(bool birthdays) => _call(
    () => _client.rpc<void>(
      'set_calendar_birthdays',
      params: {'birthdays': birthdays},
    ),
  );

  @override
  Future<String> replaceLink() =>
      _call(() => _client.rpc<String>('replace_calendar_link'));

  /// Runs a request, and turns its error into a [CalendarFeedFailure] by
  /// the error's code alone. No answer at all, or one that can't be read,
  /// is the server not reached.
  static Future<T> _call<T>(Future<T> Function() request) async {
    try {
      return await request();
    } on PostgrestException catch (error) {
      throw CalendarFeedFailure(calendarFeedProblemForCode(error.code));
    } on Object {
      throw const CalendarFeedFailure(CalendarFeedProblem.unreachable);
    }
  }
}
