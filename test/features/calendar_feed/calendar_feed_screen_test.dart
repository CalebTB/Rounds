// Calendar feed (MvpCalFeed, MvpCalFeedNew; Sprint 11): the shortened
// link and Copy, the two Add buttons, the birthdays switch, Make a new
// link, offline, and the load's error state.
import 'dart:async';

import 'package:flutter_test/flutter_test.dart';
import 'package:rounds/core/auth/stand_in/test_people.dart';
import 'package:rounds/core/theme/theme.dart';
import 'package:rounds/core/widgets/widgets.dart';
import 'package:rounds/features/calendar_feed/calendar_feed.dart';
import 'package:rounds/features/calendar_feed/calendar_feed_failure.dart';
import 'package:rounds/features/calendar_feed/calendar_feed_link.dart';
import 'package:rounds/features/calendar_feed/calendar_feed_skeleton.dart';

import '../../support/app_harness.dart';
import '../../support/fake_auth.dart';
import '../../support/fake_calendar_feed_repository.dart';
import '../../support/fake_calendar_subscriber.dart';
import '../../support/fake_link_opener.dart';
import '../../support/fake_online_status.dart';
import 'calendar_feed_kit.dart';

final sam = testPeople[0];
final boardLink = CalendarFeedLink(FakeCalendarFeedRepository.boardToken);
final newLink = CalendarFeedLink('Rt5vNw2b_Yh-3s');

void main() {
  testWidgets('it shows the board: the title, the shortened link, the '
      'buttons, what is in it and the foot', (tester) async {
    await pumpApp(tester, auth: FakeAuth.signedInAs(sam));
    await openFeed(tester);

    expect(onFeed(find.text(strings.calendarFeedTitle)), findsOneWidget);
    expect(onFeed(find.text(strings.calendarFeedBack)), findsOneWidget);
    expect(onFeed(find.text('…/ics/k7m2…x9.ics')), findsOneWidget);
    expect(onFeed(appButton(strings.calendarFeedAddApple)), findsOneWidget);
    expect(onFeed(appButton(strings.calendarFeedAddGoogle)), findsOneWidget);
    expect(onFeed(find.text(strings.calendarFeedGoogleDelay)), findsOneWidget);
    expect(onFeed(find.text(strings.calendarFeedAlways)), findsOneWidget);
    expect(birthdaysSwitch(tester).value, isTrue);
  });

  testWidgets('screen readers hear the link as your private calendar link, '
      'never its secret', (tester) async {
    final semantics = tester.ensureSemantics();
    await pumpApp(tester, auth: FakeAuth.signedInAs(sam));
    await openFeed(tester);

    expect(
      find.bySemanticsLabel(RegExp(strings.calendarFeedLinkLabel)),
      findsOneWidget,
    );
    expect(
      find.bySemanticsLabel(RegExp(FakeCalendarFeedRepository.boardToken)),
      findsNothing,
    );
    expect(find.bySemanticsLabel(RegExp('k7m2')), findsNothing);
    semantics.dispose();
  });

  testWidgets('Copy copies the whole link', (tester) async {
    final clipboard = PhoneClipboard(tester);
    await pumpApp(tester, auth: FakeAuth.signedInAs(sam));
    await openFeed(tester);

    await tester.tap(onFeed(find.byType(CopyButton)));
    await tester.pumpAndSettle();
    expect(clipboard.copied, [boardLink.full]);
  });

  testWidgets('Add to Apple Calendar offers the phone the webcal link', (
    tester,
  ) async {
    final subscriber = FakeCalendarSubscriber();
    await pumpApp(
      tester,
      auth: FakeAuth.signedInAs(sam),
      calendarSubscriber: subscriber,
    );
    await openFeed(tester);

    await tester.tap(onFeed(appButton(strings.calendarFeedAddApple)));
    await tester.pumpAndSettle();
    expect(subscriber.offered, [boardLink.webcal]);
    expect(subscriber.offered.single.scheme, 'webcal');
  });

  testWidgets('Add to Google Calendar opens Google with the link encoded', (
    tester,
  ) async {
    final links = FakeLinkOpener();
    await pumpApp(tester, auth: FakeAuth.signedInAs(sam), links: links);
    await openFeed(tester);

    await tester.tap(onFeed(appButton(strings.calendarFeedAddGoogle)));
    await tester.pumpAndSettle();
    final opened = links.opened.single;
    expect(opened.host, 'calendar.google.com');
    expect(opened.path, '/calendar/r');
    expect(opened.queryParameters['cid'], boardLink.webcal.toString());
  });

  testWidgets('an Add the phone can\'t open says so, and Retry tries again', (
    tester,
  ) async {
    final subscriber = FakeCalendarSubscriber()..takes = false;
    await pumpApp(
      tester,
      auth: FakeAuth.signedInAs(sam),
      calendarSubscriber: subscriber,
    );
    await openFeed(tester);

    await tester.tap(onFeed(appButton(strings.calendarFeedAddApple)));
    await seeToast(tester, strings.calendarFeedOpenFailed);
    await tester.tap(find.text(strings.toastRetry));
    await tester.pump();
    expect(subscriber.offered, hasLength(2));
    await tester.pumpAndSettle();
  });

  testWidgets('the birthdays switch saves at once', (tester) async {
    final feeds = FakeCalendarFeedRepository();
    await pumpApp(tester, auth: FakeAuth.signedInAs(sam), calendarFeed: feeds);
    await openFeed(tester);

    await tapSwitch(tester);
    await tester.pumpAndSettle();
    expect(feeds.saved, [false]);
    expect(birthdaysSwitch(tester).value, isFalse);
  });

  testWidgets('the switch shows the change before the server answers, and '
      'goes back with a toast when it can\'t be saved', (tester) async {
    final feeds = FakeCalendarFeedRepository()
      ..saveFailure = CalendarFeedProblem.unreachable;
    await pumpApp(tester, auth: FakeAuth.signedInAs(sam), calendarFeed: feeds);
    await openFeed(tester);

    final hold = feeds.hold = Completer<void>();
    await tapSwitch(tester);
    await tester.pump();
    expect(birthdaysSwitch(tester).value, isFalse, reason: 'at once');

    hold.complete();
    await seeToast(tester, strings.calendarFeedBirthdaysFailed);
    expect(birthdaysSwitch(tester).value, isTrue, reason: 'went back');
    await tester.pumpAndSettle();
  });

  testWidgets('Make a new link asks first; Cancel keeps the link', (
    tester,
  ) async {
    final feeds = FakeCalendarFeedRepository();
    await pumpApp(tester, auth: FakeAuth.signedInAs(sam), calendarFeed: feeds);
    await openFeed(tester);
    await tapNewLink(tester);

    expect(find.text(strings.calendarFeedNewLinkTitle), findsOneWidget);
    expect(find.text(strings.calendarFeedNewLinkMessage), findsOneWidget);
    expect(feeds.replaced, 0, reason: 'it asks first');

    await tester.tap(appButton(strings.calendarFeedNewLinkCancel));
    await tester.pumpAndSettle();
    expect(find.text(strings.calendarFeedNewLinkTitle), findsNothing);
    expect(feeds.replaced, 0);
    expect(onFeed(find.text(boardLink.short)), findsOneWidget);
  });

  testWidgets('Make a new link works in the sheet, then shows the new link '
      'and says the old one no longer works', (tester) async {
    final feeds = FakeCalendarFeedRepository();
    await pumpApp(tester, auth: FakeAuth.signedInAs(sam), calendarFeed: feeds);
    await openFeed(tester);
    await tapNewLink(tester);

    final hold = feeds.hold = Completer<void>();
    await tester.tap(appButton(strings.calendarFeedNewLinkConfirm));
    await tester.pump();
    expect(
      tester
          .widget<AppButton>(appButton(strings.calendarFeedNewLinkConfirm))
          .loading,
      isTrue,
    );
    expect(find.text(strings.calendarFeedNewLinkTitle), findsOneWidget);

    feeds.hold = null;
    hold.complete();
    await seeToast(tester, strings.calendarFeedNewLinkMade);
    await tester.pumpAndSettle();
    expect(feeds.replaced, 1);
    expect(find.text(strings.calendarFeedNewLinkTitle), findsNothing);
    expect(onFeed(find.text(newLink.short)), findsOneWidget);
    expect(onFeed(find.text(boardLink.short)), findsNothing);
  });

  testWidgets('a new link that can\'t be made keeps the old one, and Retry '
      'makes it without asking again', (tester) async {
    final feeds = FakeCalendarFeedRepository()
      ..replaceFailure = CalendarFeedProblem.unreachable;
    await pumpApp(tester, auth: FakeAuth.signedInAs(sam), calendarFeed: feeds);
    await openFeed(tester);
    await tapNewLink(tester);

    await tester.tap(appButton(strings.calendarFeedNewLinkConfirm));
    await seeToast(tester, strings.calendarFeedNewLinkFailed);
    expect(find.text(strings.calendarFeedNewLinkTitle), findsNothing);
    expect(onFeed(find.text(boardLink.short)), findsOneWidget);

    feeds.replaceFailure = null;
    await tester.tap(find.text(strings.toastRetry));
    await tester.pumpAndSettle();
    expect(find.text(strings.calendarFeedNewLinkTitle), findsNothing);
    expect(feeds.replaced, 1);
    expect(onFeed(find.text(newLink.short)), findsOneWidget);
  });

  testWidgets('offline, the switch and Make a new link are off; Copy and '
      'the link still show', (tester) async {
    final feeds = FakeCalendarFeedRepository();
    final online = FakeOnlineStatus(online: false);
    await pumpApp(
      tester,
      auth: FakeAuth.signedInAs(sam),
      calendarFeed: feeds,
      online: online,
    );
    await openFeed(tester);

    expect(birthdaysSwitch(tester).onChanged, isNull);
    await tapNewLink(tester);
    expect(find.text(strings.calendarFeedNewLinkTitle), findsNothing);
    expect(feeds.replaced, 0);
    expect(onFeed(find.byType(CopyButton)), findsOneWidget);

    online.online = true;
    await tester.pumpAndSettle();
    expect(birthdaysSwitch(tester).onChanged, isNotNull);
  });

  testWidgets('a feed that can\'t load shows the error state; Try again '
      'loads it', (tester) async {
    final feeds = FakeCalendarFeedRepository()
      ..readFailure = CalendarFeedProblem.unreachable;
    await pumpApp(tester, auth: FakeAuth.signedInAs(sam), calendarFeed: feeds);
    await openFeed(tester);

    expect(
      onFeed(find.text(strings.calendarFeedLoadFailedTitle)),
      findsOneWidget,
    );

    feeds
      ..readFailure = null
      ..feed = const CalendarFeed(token: 'Rt5vNw2b_Yh-3s', birthdays: false);
    await tester.tap(onFeed(find.text(strings.errorStateTryAgain)));
    await tester.pumpAndSettle();
    expect(onFeed(find.text(newLink.short)), findsOneWidget);
    expect(birthdaysSwitch(tester).value, isFalse);
  });

  testWidgets('while the feed loads, the skeleton shows under the title', (
    tester,
  ) async {
    final feeds = FakeCalendarFeedRepository()..hold = Completer<void>();
    await pumpApp(tester, auth: FakeAuth.signedInAs(sam), calendarFeed: feeds);
    await openFeed(tester, settle: false);
    await tester.pump(AppDurations.durationSlow);

    expect(onFeed(find.byType(CalendarFeedSkeleton)), findsOneWidget);
    expect(onFeed(find.text(strings.calendarFeedTitle)), findsOneWidget);

    feeds.hold!.complete();
    await tester.pumpAndSettle();
    expect(onFeed(find.byType(CalendarFeedSkeleton)), findsNothing);
    expect(onFeed(find.text(boardLink.short)), findsOneWidget);
  });

  testWidgets('back goes to Settings', (tester) async {
    await pumpApp(tester, auth: FakeAuth.signedInAs(sam));
    await openFeed(tester);

    await tester.tap(onFeed(find.text(strings.calendarFeedBack)));
    await tester.pumpAndSettle();
    expect(onFeed(find.text(strings.calendarFeedTitle)), findsNothing);
  });
}
