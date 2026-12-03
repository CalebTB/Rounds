// The addresses made from a feed's token (MvpCalFeed), and the subscriber
// that hands only a webcal:// link to the phone.
import 'package:flutter_test/flutter_test.dart';
import 'package:rounds/core/calendar/url_launcher_calendar_subscriber.dart';
import 'package:rounds/features/calendar_feed/calendar_feed_link.dart';

const base = 'https://abc.supabase.co/functions/v1/ics';

void main() {
  final link = CalendarFeedLink('k7m2Qz8pLw4x9', base: base);

  test('the full link is the base, the token and .ics', () {
    expect(link.full, '$base/k7m2Qz8pLw4x9.ics');
  });

  test('it shows shortened as the board does', () {
    expect(link.short, '…/ics/k7m2…x9.ics');
  });

  test('a token too short to shorten shows whole', () {
    expect(CalendarFeedLink('abc', base: base).short, '…/ics/abc.ics');
  });

  test('Apple gets the same link as webcal://', () {
    expect(
      link.webcal.toString(),
      'webcal://abc.supabase.co/functions/v1/ics/k7m2Qz8pLw4x9.ics',
    );
  });

  test("Google gets its add-from-link page with the webcal link encoded", () {
    expect(
      link.google.toString(),
      'https://calendar.google.com/calendar/r?cid='
      'webcal%3A%2F%2Fabc.supabase.co%2Ffunctions%2Fv1%2Fics%2F'
      'k7m2Qz8pLw4x9.ics',
    );
    expect(link.google.queryParameters['cid'], link.webcal.toString());
  });

  group('UrlLauncherCalendarSubscriber', () {
    test('hands a webcal link to the phone', () async {
      final launched = <Uri>[];
      final subscriber = UrlLauncherCalendarSubscriber(
        launch: (uri) async {
          launched.add(uri);
          return true;
        },
      );
      expect(await subscriber.subscribe(link.webcal), isTrue);
      expect(launched, [link.webcal]);
    });

    test('refuses any other scheme before it reaches the phone', () async {
      final launched = <Uri>[];
      final subscriber = UrlLauncherCalendarSubscriber(
        launch: (uri) async {
          launched.add(uri);
          return true;
        },
      );
      expect(await subscriber.subscribe(Uri.parse('tel:123')), isFalse);
      expect(await subscriber.subscribe(link.google), isFalse);
      expect(launched, isEmpty);
    });

    test('a phone that throws is a failed open', () async {
      final subscriber = UrlLauncherCalendarSubscriber(
        launch: (_) async => throw Exception('no app'),
      );
      expect(await subscriber.subscribe(link.webcal), isFalse);
    });
  });
}
