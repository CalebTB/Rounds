// The calendar feed repository's requests, against a stand-in for
// Supabase's REST API: each server function's name and arguments, how the
// answers are read, and how each server error code becomes a problem the
// screen can word.
import 'package:flutter_test/flutter_test.dart';
import 'package:rounds/features/calendar_feed/calendar_feed.dart';
import 'package:rounds/features/calendar_feed/calendar_feed_failure.dart';
import 'package:rounds/features/calendar_feed/supabase_calendar_feed_repository.dart';

import '../../support/fake_postgrest.dart';

Matcher failsWith(CalendarFeedProblem problem) => throwsA(
  isA<CalendarFeedFailure>().having((f) => f.problem, 'problem', problem),
);

void main() {
  late FakePostgrest server;
  late SupabaseCalendarFeedRepository feeds;

  setUp(() async {
    server = await FakePostgrest.start();
    feeds = SupabaseCalendarFeedRepository(server.client);
  });
  tearDown(() => server.stop());

  test('myFeed calls my_calendar_feed and reads its one row', () async {
    server.answer = (_) => (
      status: 200,
      body: [
        {'token': 'k7m2Qz8pLw4x9', 'birthdays': false},
      ],
    );
    final feed = await feeds.myFeed();

    expect(server.seen.single.target, 'rpc/my_calendar_feed');
    expect(feed, const CalendarFeed(token: 'k7m2Qz8pLw4x9', birthdays: false));
  });

  test('setBirthdays sends the value to set_calendar_birthdays', () async {
    server.answer = (_) => (status: 204, body: null);
    await feeds.setBirthdays(true);

    final request = server.seen.single;
    expect(request.target, 'rpc/set_calendar_birthdays');
    expect(request.body, {'birthdays': true});
  });

  test(
    'replaceLink calls replace_calendar_link and returns the new token',
    () async {
      server.answer = (_) => (status: 200, body: 'Rt5vNw2b_Yh-3s');
      expect(await feeds.replaceLink(), 'Rt5vNw2b_Yh-3s');
      expect(server.seen.single.target, 'rpc/replace_calendar_link');
    },
  );

  final codes = {
    '42501': CalendarFeedProblem.refused,
    'RD001': CalendarFeedProblem.refused,
    '23514': CalendarFeedProblem.unreachable,
    'PGRST301': CalendarFeedProblem.unreachable,
  };
  for (final MapEntry(key: code, value: problem) in codes.entries) {
    test('$code is ${problem.name}, by the code alone', () async {
      server.answer = (_) => postgrestError(code, message: 'not_signed_in');
      await expectLater(feeds.myFeed(), failsWith(problem));
      await expectLater(feeds.setBirthdays(false), failsWith(problem));
      await expectLater(feeds.replaceLink(), failsWith(problem));
    });
  }

  test('an answer that can\'t be read is unreachable', () async {
    server.answer = (_) => (status: 200, body: <Object>[]);
    await expectLater(
      feeds.myFeed(),
      failsWith(CalendarFeedProblem.unreachable),
    );
  });

  test('no connection is unreachable', () async {
    await server.goOffline();
    await expectLater(
      feeds.replaceLink(),
      failsWith(CalendarFeedProblem.unreachable),
    );
  });
}
