// An event's cover on Home and the Events tab (V2HomeUpNextCover,
// V2HomeOnNow, V2HomeCover, V2EventsCovers, V2EventsPastCover), and a card
// with one growing into its event (Motion 61 · A cover opens its event).
import 'dart:async';

import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:rounds/core/clock/calendar_day.dart';
import 'package:rounds/core/clock/clock_time.dart';
import 'package:rounds/core/theme/event_cover_amounts.dart';
import 'package:rounds/core/theme/theme.dart';
import 'package:rounds/core/widgets/widgets.dart';
import 'package:rounds/features/event/event_screen.dart';
import 'package:rounds/features/events/event_card.dart';
import 'package:rounds/features/events/event_start.dart';
import 'package:rounds/features/events/past_event_card.dart';
import 'package:rounds/features/events/rsvp_response.dart';
import 'package:rounds/features/home/home_rsvp_card.dart';
import 'package:rounds/features/home/last_event.dart';
import 'package:rounds/features/home/last_event_section.dart';
import 'package:rounds/features/home/up_next_card.dart';
import 'package:rounds/features/photos/cover/event_cover_picture.dart';
import 'package:rounds/features/photos/data/event_photo_failure.dart';
import 'package:rounds/features/photos/data/photo_album.dart';
import 'package:rounds/features/photos/data/photos_pass.dart';

import '../../../support/app_harness.dart';
import 'cover_test_kit.dart';

/// Tonight's Bonfire night and Game night the week after, both with a
/// cover, and Lake day, over on [lakeDay], with one too and 18 photos.
class _Covers {
  _Covers({
    PhotosPass pass = withPlus,
    CalendarDay lakeDay = const CalendarDay(2026, 11, 21),
    bool lakePhotos = true,
  }) {
    final (world, tonight) = coverWorld(pass: pass, upcoming: true);
    this.world = world;
    this.tonight = tonight;
    String add(String title, CalendarDay day) => world.friendsgiving(
      host: sam,
      title: title,
      start: StartsAt(zone.momentAt(day, const ClockTime(18, 0))),
    );
    later = add('Game night', const CalendarDay(2026, 12, 5));
    lake = add('Lake day', lakeDay);
    world
      ..answers(tonight, {alex: RsvpResponse.going})
      ..answers(lake, {alex: RsvpResponse.going, sam: RsvpResponse.going});
    world.photos
      ..cover(later, 'g1', add: true)
      ..cover(lake, 'l1', add: true)
      ..albums = {
        world.groupId: PhotoAlbum([
          if (lakePhotos)
            AlbumEvent(
              eventId: lake,
              title: 'Lake day',
              start: null,
              photoCount: 18,
              newest: [photoOf('l1', eventId: lake)],
            ),
        ]),
      };
  }

  late final EventWorld world;
  late final String tonight;
  late final String later;
  late final String lake;
}

/// Covers that are asked for and don't come until [answer] is complete;
/// everything else answers.
class _SlowCovers extends FakeEventPhotos {
  _SlowCovers(FakeEventPhotos all)
    : super(byEvent: all.byEvent, albums: all.albums, passes: all.passes);

  final answer = Completer<void>();

  @override
  Future<Map<String, String>> covers() async {
    await answer.future;
    return super.covers();
  }
}

final _upNext = find.byType(UpNextCard);
final _last = find.byType(LastEventSection);
Finder _row(String title) =>
    find.ancestor(of: find.text(title), matching: find.byType(HomeRsvpCard));

void main() {
  group('Home', () {
    testWidgets('Up next has its cover across its top, and a row under '
        'Coming up a small one at its end', (tester) async {
      final covers = _Covers();
      await pumpPhotos(tester, covers.world);
      final card = tester.getRect(_upNext);
      final top = tester.getRect(coversIn(_upNext));
      expect(top.height, EventCoverAmounts.upNext);
      expect(top.width, card.width);
      expect(top.top, card.top);

      final small = tester.getRect(coversIn(_row('Game night')));
      expect(small.width, EventCoverAmounts.rowWidth);
      expect(small.height, EventCoverAmounts.rowHeight);
    });

    testWidgets('a free group has them too, and no Last weekend', (
      tester,
    ) async {
      final covers = _Covers(pass: neverPlus);
      await pumpPhotos(tester, covers.world);
      expect(coversIn(_upNext), findsOneWidget);
      expect(coversIn(_row('Game night')), findsOneWidget);
      expect(find.text('Lake day'), findsNothing);
      expect(find.text(strings.eventCoverSeePhotos), findsNothing);
      expect(find.textContaining('Rounds+'), findsNothing);
    });

    testWidgets('with no cover the card is as it was', (tester) async {
      final (world, _) = coverWorld(upcoming: true, cover: null);
      await pumpPhotos(tester, world);
      expect(coversIn(_upNext).hitTestable(), findsNothing);
      expect(tester.getSize(_upNext).height, greaterThan(0));
    });

    testWidgets('Home shows without covers when they can\'t be read', (
      tester,
    ) async {
      final covers = _Covers();
      covers.world.photos.failure = EventPhotoFailureKind.offline;
      await pumpPhotos(tester, covers.world);
      expect(tester.takeException(), isNull);
      expect(_upNext, findsOneWidget);
      expect(coversIn(_row('Game night')), findsNothing);
    });

    testWidgets('Home doesn\'t wait for ever for covers that never come: it '
        'shows without them, and they show if they do', (tester) async {
      final covers = _Covers();
      final slow = _SlowCovers(covers.world.photos);
      await pumpPhotos(tester, covers.world, photos: slow);
      expect(_upNext, findsOneWidget);
      expect(coversIn(_upNext).hitTestable(), findsNothing);
      expect(find.text(strings.errorStateTryAgain), findsNothing);

      // Asked again, and still not there: Home stays as it is.
      slow.heard(null);
      await tester.pumpAndSettle();
      expect(_upNext, findsOneWidget);

      slow.answer.complete();
      await tester.pumpAndSettle();
      expect(coversIn(_upNext).hitTestable(), findsOneWidget);
    });

    testWidgets('a cover changed on another phone follows while Home shows', (
      tester,
    ) async {
      final covers = _Covers();
      await pumpPhotos(tester, covers.world);
      covers.world.photos
        ..cover(covers.later, null)
        ..heard(covers.later);
      await tester.pumpAndSettle();
      expect(coversIn(_row('Game night')), findsNothing);
      expect(coversIn(_upNext), findsOneWidget);
    });

    testWidgets('Up next reads On now from the moment the event starts '
        '(V2HomeOnNow)', (tester) async {
      final covers = _Covers();
      await pumpPhotos(tester, covers.world);
      final upNext = strings.homeUpNext.toUpperCase();
      final onNow = strings.eventCoverOnNow.toUpperCase();
      expect(find.text(upNext), findsOneWidget);
      expect(find.text(onNow), findsNothing);
      // Noon to 7 PM.
      covers.world.clock.current = covers.world.clock.current.add(
        const Duration(hours: 7),
      );
      await tester.pump(const Duration(hours: 7));
      await tester.pumpAndSettle();
      expect(find.text(onNow), findsOneWidget);
      expect(find.text(upNext), findsNothing);
    });

    testWidgets('Last weekend: the last event with its cover, who went and '
        'how many photos, and See photos opens them (V2HomeCover)', (
      tester,
    ) async {
      final covers = _Covers();
      await pumpPhotos(tester, covers.world);
      expect(
        find.descendant(
          of: _last,
          matching: find.text(strings.eventCoverLastWeekend),
        ),
        findsOneWidget,
      );
      expect(find.text('2 went · 18 photos'), findsOneWidget);
      expect(
        tester.getRect(coversIn(_last)).height,
        EventCoverAmounts.pastCard,
      );
      // Between Up next and Coming up.
      expect(
        tester.getTopLeft(_last).dy,
        greaterThanOrEqualTo(tester.getBottomLeft(_upNext).dy),
      );
      expect(
        tester.getBottomLeft(_last).dy,
        lessThanOrEqualTo(tester.getTopLeft(_row('Game night')).dy),
      );

      await tester.ensureVisible(find.text(strings.eventCoverSeePhotos));
      await tester.pumpAndSettle();
      await tester.tap(find.text(strings.eventCoverSeePhotos));
      await tester.pumpAndSettle();
      expectOnPhotos(tester);
      expect(onEvent(find.text('Lake day')), findsWidgets);
    });

    testWidgets('no Last weekend for an event with no photos, or one more '
        'than a week over', (tester) async {
      await pumpPhotos(tester, _Covers(lakePhotos: false).world);
      expect(find.text('Lake day'), findsNothing);
      await tester.pumpWidget(const SizedBox());
      await pumpPhotos(
        tester,
        _Covers(lakeDay: const CalendarDay(2026, 11, 19)).world,
      );
      expect(find.text('Lake day'), findsNothing);
    });

    test('its heading says when: this weekend, last weekend or this past '
        'week', () {
      String heading(CalendarDay day, CalendarDay today) =>
          lastEventHeading(strings, day: day, today: today);
      const friday = CalendarDay(2026, 11, 20);
      expect(
        heading(friday, const CalendarDay(2026, 11, 22)),
        strings.eventCoverThisWeekend,
      );
      expect(
        heading(friday, const CalendarDay(2026, 11, 23)),
        strings.eventCoverLastWeekend,
      );
      expect(
        heading(
          const CalendarDay(2026, 11, 25),
          const CalendarDay(2026, 11, 28),
        ),
        strings.eventCoverPastWeek,
      );
    });
  });

  group('Events', () {
    testWidgets('an upcoming row has a small cover at its end '
        '(V2EventsCovers)', (tester) async {
      final covers = _Covers();
      await pumpPhotos(tester, covers.world);
      await openTab(tester, strings.tabEvents);
      for (final title in ['Bonfire night', 'Game night']) {
        final row = find
            .ancestor(of: find.text(title), matching: find.byType(EventCard))
            .hitTestable();
        final small = tester.getRect(coversIn(row));
        expect(
          small.size,
          const Size(EventCoverAmounts.rowWidth, EventCoverAmounts.rowHeight),
        );
        expect(small.right, lessThan(tester.getRect(row).right));
        expect(
          small.left,
          greaterThan(tester.getRect(find.text(title).hitTestable()).left),
        );
      }
    });

    testWidgets('a past event\'s card has its cover across its top, and says '
        'how many photos (V2EventsPastCover)', (tester) async {
      final covers = _Covers();
      await pumpPhotos(tester, covers.world);
      await openTab(tester, strings.tabEvents);
      await tester.tap(find.text(strings.eventsViewPast));
      await tester.pumpAndSettle();
      final card = find.byType(PastEventCard).hitTestable();
      expect(tester.getRect(coversIn(card)).height, EventCoverAmounts.pastCard);
      expect(
        find.descendant(of: card, matching: find.text('2 went · 18 photos')),
        findsOneWidget,
      );
    });

    testWidgets('Rounds+ ending while the app is away takes the photo count '
        'off a past card', (tester) async {
      final covers = _Covers();
      await pumpPhotos(tester, covers.world);
      await openTab(tester, strings.tabEvents);
      await tester.tap(find.text(strings.eventsViewPast));
      await tester.pumpAndSettle();
      expect(find.text('2 went · 18 photos').hitTestable(), findsOneWidget);

      covers.world.photos.passes = {covers.world.groupId: lapsedPlus};
      for (final state in const [
        AppLifecycleState.inactive,
        AppLifecycleState.hidden,
        AppLifecycleState.paused,
        AppLifecycleState.hidden,
        AppLifecycleState.inactive,
        AppLifecycleState.resumed,
      ]) {
        tester.binding.handleAppLifecycleStateChanged(state);
      }
      await tester.pumpAndSettle();
      expect(find.text('2 went').hitTestable(), findsOneWidget);
      expect(find.textContaining('photos').hitTestable(), findsNothing);
    });

    testWidgets('a free group\'s past card has its cover, and says nothing '
        'of photos', (tester) async {
      final covers = _Covers(pass: neverPlus);
      await pumpPhotos(tester, covers.world);
      await openTab(tester, strings.tabEvents);
      await tester.tap(find.text(strings.eventsViewPast));
      await tester.pumpAndSettle();
      expect(coversIn(find.byType(PastEventCard)), findsOneWidget);
      expect(find.text('2 went'), findsOneWidget);
    });
  });

  group('Motion 61: a card with a cover grows into its event', () {
    /// Where the picture on its way is: the one cover drawn by the route,
    /// in no card and on no page. Null while there is none.
    Rect? flying(WidgetTester tester) {
      final all = [
        for (final element in find.byType(EventCoverPicture).evaluate())
          if (element.findAncestorWidgetOfExactType<CardOpenPicture>() == null)
            element,
      ];
      if (all.isEmpty) return null;
      final box = all.single.renderObject! as RenderBox;
      return box.localToGlobal(Offset.zero) & box.size;
    }

    testWidgets('its picture grows to the top of the event, on Settle, never '
        'stretched, and shrinks back into the card', (tester) async {
      final covers = _Covers();
      await pumpPhotos(tester, covers.world);
      final from = tester.getRect(coversIn(_upNext));
      await tester.tap(find.text('Bonfire night').hitTestable());
      await tester.pump();
      await tester.pump();
      await frames(tester, AppDurations.durationBase * 0.4);
      final on = flying(tester);
      expect(on, isNotNull);
      expect(on!.top, lessThan(from.top));
      expect(on.width, greaterThan(from.width));
      await tester.pumpAndSettle();
      expect(flying(tester), isNull);
      expectCovered(tester);

      await tester.tap(
        find
            .bySemanticsLabel(strings.topBarBack(strings.tabHome))
            .hitTestable(),
      );
      await tester.pumpAndSettle();
      expect(find.byType(EventScreen), findsNothing);
      expect(tester.getRect(coversIn(_upNext)), from);
    });

    testWidgets('with Reduce Motion on nothing grows', (tester) async {
      reduceMotion(tester);
      final covers = _Covers();
      await pumpPhotos(tester, covers.world);
      await tester.tap(find.text('Bonfire night').hitTestable());
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 60));
      expect(flying(tester), isNull);
      await tester.pumpAndSettle();
      expectCovered(tester);
    });
  });
}
