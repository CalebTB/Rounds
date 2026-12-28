// The cover's screens on the smallest and largest phones, up to the
// largest text (photos-2 Part C; build rule 3): nothing clipped, nothing
// covered, no word broken.
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';
import 'package:rounds/core/clock/calendar_day.dart';
import 'package:rounds/core/clock/clock_time.dart';
import 'package:rounds/core/navigation/app_routes.dart';
import 'package:rounds/core/widgets/sheet/app_sheet_panel.dart';
import 'package:rounds/core/widgets/widgets.dart';
import 'package:rounds/features/event/event_screen.dart';
import 'package:rounds/features/event_form/event_cover_row.dart';
import 'package:rounds/features/events/event_start.dart';
import 'package:rounds/features/events/rsvp_response.dart';
import 'package:rounds/features/home/home_screen.dart';
import 'package:rounds/features/home/up_next_card.dart';
import 'package:rounds/features/photos/cover/cover_bar.dart';
import 'package:rounds/features/photos/cover/cover_pick_screen.dart';
import 'package:rounds/features/photos/data/event_photo_failure.dart';
import 'package:rounds/features/photos/data/photo_album.dart';

import '../../../support/app_harness.dart';
import '../../../support/one_line_words.dart';
import '../../../support/reachable.dart';
import '../../../support/real_font.dart';
import 'cover_test_kit.dart';

void main() {
  setUpAll(loadRoboto);

  for (final phone in [smallestPhone, everydayPhone, largestPhone]) {
    for (final scale in phoneTextScales) {
      final where = 'on the ${phone.name} at ${scale}x text';

      testWidgets('V2CoverFailed: what went wrong and Try again are whole, '
          'under the bar $where', (tester) async {
        final (world, id) = freeCoverWorld(covered: false);
        await pumpPhotos(
          tester,
          world,
          phone: phone,
          textScale: scale,
          picker: FakePhotoPicker(photo: testPhotoBytes),
          ids: ['k1', 'n1'],
        );
        await openEvent(tester, id);
        storeOf(tester).fails['start n1 as cover'] = [
          EventPhotoFailureKind.refused,
        ];
        await tester.tap(more);
        await tester.pumpAndSettle();
        await tester.ensureVisible(find.text(strings.eventCoverTitle));
        await tester.pumpAndSettle();
        await tester.tap(find.text(strings.eventCoverTitle));
        await tester.pumpAndSettle();
        expect(tester.takeException(), isNull);
        final cover = tester.getRect(coverTop);
        final bar = tester.getRect(find.byType(CoverBar));
        for (final words in [
          strings.eventCoverUploadFailed,
          strings.eventCoverUploadFailedNote,
          strings.eventCoverTryAgain,
        ]) {
          final at = tester.getRect(find.text(words));
          expect(at.top, greaterThanOrEqualTo(bar.bottom), reason: words);
          expect(at.bottom, lessThanOrEqualTo(cover.bottom), reason: words);
          expect(at.left, greaterThanOrEqualTo(0), reason: words);
          expect(at.right, lessThanOrEqualTo(phone.size.width), reason: words);
        }
        expectNoBrokenWords(tester, within: find.byType(EventScreen));
      });

      testWidgets('V2CoverPick: the card, the line and No cover $where', (
        tester,
      ) async {
        final (world, id) = coverWorld();
        await pumpPhotos(tester, world, phone: phone, textScale: scale);
        await openEvent(tester, id);
        await tester.tap(more);
        await tester.pumpAndSettle();
        expectNoBrokenWords(tester, within: find.byType(AppSheetPanel));
        await tester.ensureVisible(find.text(strings.eventCoverTitle));
        await tester.pumpAndSettle();
        await tester.tap(find.text(strings.eventCoverTitle));
        await tester.pumpAndSettle();
        expect(tester.takeException(), isNull);
        await expectReachable(tester, find.text(strings.eventCoverNone));
        await expectReachable(
          tester,
          find.text(strings.eventCoverPickNote),
          tappable: false,
        );
        await expectReachable(tester, find.text(strings.eventCoverDone));
        expectNoBrokenWords(tester, within: find.byType(CoverPickScreen));
      });

      testWidgets('Home with covers, and Last weekend $where', (tester) async {
        final (world, id) = coverWorld(upcoming: true);
        String add(String title, CalendarDay day) => world.friendsgiving(
          host: sam,
          title: title,
          start: StartsAt(zone.momentAt(day, const ClockTime(18, 0))),
        );
        final lake = add('Lake day', const CalendarDay(2026, 11, 21));
        final later = add('Game night', const CalendarDay(2026, 12, 5));
        world
          ..answers(id, {alex: RsvpResponse.going})
          ..answers(lake, {alex: RsvpResponse.going});
        world.photos
          ..cover(lake, 'l1', add: true)
          ..cover(later, 'g1', add: true)
          ..albums = {
            world.groupId: PhotoAlbum([
              AlbumEvent(
                eventId: lake,
                title: 'Lake day',
                start: null,
                photoCount: 18,
                newest: [photoOf('l1', eventId: lake)],
              ),
            ]),
          };
        await pumpPhotos(tester, world, phone: phone, textScale: scale);
        expect(tester.takeException(), isNull);
        expect(coversIn(find.byType(UpNextCard)), findsOneWidget);
        await expectReachable(
          tester,
          find.text(strings.eventCoverLastWeekend),
          tappable: false,
        );
        await expectReachable(tester, find.text(strings.eventCoverSeePhotos));
        // A card's title keeps to one line, ending in "…" by design; beside
        // a small cover its longest word is still whole.
        expect(find.text('Lake day'), findsOneWidget);
        expect(find.text('Game night'), findsOneWidget);
        expectNoBrokenWordsWithEllipses(
          tester,
          within: find.byType(HomeScreen),
        );
      });

      testWidgets('the form\'s row, before and after a pick $where', (
        tester,
      ) async {
        final world = EventWorld(sam);
        await pumpPhotos(
          tester,
          world,
          phone: phone,
          textScale: scale,
          picker: FakePhotoPicker(photo: testPhotoBytes),
        );
        GoRouter.of(
          tester.element(find.byType(AppTabBar)),
        ).push(AppRoutes.newEvent);
        await tester.pumpAndSettle();
        final row = find.byType(EventCoverRow);
        Finder button(String label) => find.descendant(
          of: row,
          matching: find.byWidgetPredicate(
            (widget) => widget is AppButton && widget.label == label,
          ),
        );
        await expectReachable(tester, button(strings.eventCoverAdd));
        expectNoBrokenWords(tester, within: row);
        await tester.tap(button(strings.eventCoverAdd));
        await tester.pumpAndSettle();
        await expectReachable(tester, button(strings.eventCoverChange));
        expect(tester.takeException(), isNull);
        expectNoBrokenWords(tester, within: row);
      });
    }
  }
}
