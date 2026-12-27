// The album, its Crew card and its Group settings row hold on the
// smallest and the largest phone, at the default and the largest text:
// every word readable and none broken, nothing cut short (photos-1 Part
// D, build rule 3).
import 'dart:async';

import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:rounds/core/clock/calendar_day.dart';
import 'package:rounds/core/widgets/widgets.dart';
import 'package:rounds/features/photos/album/album_body.dart';
import 'package:rounds/features/photos/album/album_crew_card.dart';
import 'package:rounds/features/photos/album/album_year_chips.dart';
import 'package:rounds/features/photos/album/photo_album_screen.dart';
import 'package:rounds/features/photos/data/photo_album.dart';

import '../../../support/app_harness.dart';
import '../../../support/one_line_words.dart';
import '../../../support/reachable.dart';
import '../../../support/real_font.dart';
import '../../crew/crew_test_kit.dart';
import '../../manage/manage_test_kit.dart' hide sam;
import 'album_test_kit.dart';

/// The board's album, with a name too long for its two lines on top.
const _longName =
    'The very long weekend at the snow cabin with everyone and the dogs';
final _album = PhotoAlbum([
  albumEvent('long', _longName, const CalendarDay(2027, 1, 16), 1234),
  ...boardAlbum.events,
]);

Finder _pill(int year) => find.descendant(
  of: find.byType(AlbumYearChips),
  matching: find.widgetWithText(Pressable, '$year'),
);

void main() {
  setUpAll(loadRoboto);

  for (final phone in [smallestPhone, largestPhone]) {
    for (final scale in phoneTextScales) {
      final at = 'on the ${phone.name} at ${scale}x text';

      testWidgets('the album holds $at', (tester) async {
        final album = AlbumWorld(album: _album, pass: lapsed);
        await album.pump(tester, phone: phone, textScale: scale);
        await album.open(tester);
        expect(tester.takeException(), isNull);

        final list = onAlbum(find.byType(CustomScrollView));
        await expectReachable(
          tester,
          onAlbum(find.text(strings.photosAlbumTitle)),
          tappable: false,
        );
        for (final year in [2027, 2026]) {
          await expectReachable(tester, _pill(year), whole: true);
        }
        // The list keeps at least half the room under the top bar.
        expect(
          tester.getSize(list).height,
          greaterThanOrEqualTo(
            tester.getSize(onAlbum(find.byType(AlbumBody))).height / 2 - 1,
          ),
        );
        final scroller = find
            .descendant(of: list, matching: find.byType(Scrollable))
            .first;
        for (final event in _album.events) {
          // The list makes only the events near the screen.
          final name = onAlbum(find.text(event.title));
          await tester.scrollUntilVisible(
            name,
            phone.size.height / 4,
            scrollable: scroller,
          );
          if (event.title == _longName) {
            // A name stops at two lines, with "…" (Decided).
            final box = tester.getRect(name);
            expect(box.left, greaterThanOrEqualTo(0));
            expect(box.right, lessThanOrEqualTo(phone.size.width));
          } else {
            await expectReachable(tester, name, tappable: false);
          }
          expectNoBrokenWordsWithEllipses(
            tester,
            within: find.byType(PhotoAlbumScreen),
          );
        }
        expect(tester.takeException(), isNull);

        // A jump from the end of the list back to the top.
        await tester.tap(_pill(2027));
        await tester.pumpAndSettle();
        expect(tester.takeException(), isNull);
        await expectReachable(
          tester,
          onAlbum(find.text(strings.photosAlbumTitle)),
          tappable: false,
        );
      });

      testWidgets('the empty album holds $at', (tester) async {
        final album = AlbumWorld();
        await album.pump(tester, phone: phone, textScale: scale);
        await album.open(tester);
        expect(tester.takeException(), isNull);

        for (final words in [
          strings.photosAlbumTitle,
          strings.photosAlbumEmptyTitle,
          strings.photosAlbumEmptyMessage,
        ]) {
          await expectReachable(
            tester,
            onAlbum(find.text(words)),
            tappable: false,
          );
        }
        await expectReachable(
          tester,
          onAlbum(
            find.widgetWithText(AppButton, strings.photosAlbumEmptyAction),
          ).first,
          whole: true,
        );
        expectNoBrokenWords(tester, within: find.byType(PhotoAlbumScreen));
        expect(tester.takeException(), isNull);
      });

      testWidgets('the loading and the failed album hold $at', (tester) async {
        final album = AlbumWorld(album: _album);
        await album.pump(tester, phone: phone, textScale: scale);
        album.photos.hold = Completer<void>();
        await album.open(tester, settle: false);
        await tester.pump(const Duration(seconds: 1));
        expect(tester.takeException(), isNull);

        album.photos.hold!.completeError(StateError('down'));
        album.photos.hold = null;
        await tester.pumpAndSettle();
        expect(tester.takeException(), isNull);
        for (final words in [
          strings.photosAlbumLoadFailedTitle,
          strings.photosAlbumLoadFailedMessage,
        ]) {
          await expectReachable(
            tester,
            onAlbum(find.text(words)),
            tappable: false,
          );
        }
        expectNoBrokenWords(tester, within: find.byType(PhotoAlbumScreen));
        expect(tester.takeException(), isNull);
      });

      testWidgets('the Crew card and the Group settings row hold $at', (
        tester,
      ) async {
        final album = AlbumWorld(album: _album);
        await album.pump(tester, phone: phone, textScale: scale);
        await openCrew(tester);
        expect(tester.takeException(), isNull);
        final card = onCrew(find.byType(AlbumCrewCard));
        for (final words in [
          strings.photosAlbumTitle,
          strings.photosAlbumCardLine(_album.photoCount, _longName),
        ]) {
          await expectReachable(
            tester,
            find.descendant(of: card, matching: find.text(words)),
          );
        }
        expectNoBrokenWords(tester, within: card);
        expect(tester.takeException(), isNull);

        await openManage(tester);
        expect(tester.takeException(), isNull);
        final row = manageRow(strings.photosAlbumTitle);
        await expectReachable(tester, row, whole: true);
        expectNoBrokenWords(tester, within: row);
        expect(tester.takeException(), isNull);
      });
    }
  }
}
