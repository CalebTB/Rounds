import 'dart:async';

import 'package:rounds/features/calendar_feed/calendar_feed.dart';
import 'package:rounds/features/calendar_feed/calendar_feed_failure.dart';
import 'package:rounds/features/calendar_feed/calendar_feed_repository.dart';

/// Your calendar feed in memory: [feed], with token "k7m2Qz8pLw4x9" (the
/// board's "…/ics/k7m2…x9.ics") and birthdays in, unless a test gives its
/// own. Each new link takes the next of [newTokens].
///
/// [readFailure], [saveFailure] and [replaceFailure] make the read, the
/// birthdays switch's save and a new link fail with them. While [hold] is
/// set every request waits on it first. [saved] keeps each birthdays value
/// sent, and [replaced] counts the new links made.
class FakeCalendarFeedRepository implements CalendarFeedRepository {
  FakeCalendarFeedRepository({
    this.feed = const CalendarFeed(token: boardToken, birthdays: true),
    List<String>? newTokens,
  }) : newTokens = newTokens ?? ['Rt5vNw2b_Yh-3s'];

  /// A token the board's shortened link is made from.
  static const boardToken = 'k7m2Qz8pLw4x9';

  CalendarFeed feed;
  final List<String> newTokens;
  CalendarFeedProblem? readFailure;
  CalendarFeedProblem? saveFailure;
  CalendarFeedProblem? replaceFailure;
  Completer<void>? hold;
  final saved = <bool>[];
  int replaced = 0;
  int reads = 0;

  @override
  Future<CalendarFeed> myFeed() async {
    reads++;
    await hold?.future;
    final failure = readFailure;
    if (failure != null) throw CalendarFeedFailure(failure);
    return feed;
  }

  @override
  Future<void> setBirthdays(bool birthdays) async {
    await hold?.future;
    final failure = saveFailure;
    if (failure != null) throw CalendarFeedFailure(failure);
    saved.add(birthdays);
    feed = feed.copyWith(birthdays: birthdays);
  }

  @override
  Future<String> replaceLink() async {
    await hold?.future;
    final failure = replaceFailure;
    if (failure != null) throw CalendarFeedFailure(failure);
    final token = newTokens[replaced % newTokens.length];
    replaced++;
    feed = feed.copyWith(token: token);
    return token;
  }
}
