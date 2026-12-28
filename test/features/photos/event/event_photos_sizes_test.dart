// The event's two pages and its Photos page on the smallest and largest
// phones, up to the largest text (photos-1 Part B; build rule 3): nothing
// clipped, nothing covered, no word broken.
import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:rounds/core/widgets/sheet/app_sheet_panel.dart';
import 'package:rounds/core/widgets/widgets.dart';
import 'package:rounds/features/event/event_screen.dart';
import 'package:rounds/features/photos/data/event_photo_failure.dart';
import 'package:rounds/features/photos/event/event_pages.dart';
import 'package:rounds/features/photos/event/event_pages_bar.dart';
import 'package:rounds/features/photos/event/event_photo_entry_tile.dart';
import 'package:rounds/features/photos/event/event_photos_states.dart';
import 'package:rounds/features/photos/event/event_photos_status.dart';

import '../../../support/app_harness.dart';
import '../../../support/reachable.dart';
import '../../../support/real_font.dart';
import 'event_photos_kit.dart';

/// Scrolls the page showing until the switch is just under the top bar,
/// or as near as the page goes, as a friend would to reach it.
Future<void> _bringSwitchUp(WidgetTester tester) async {
  final page = find.descendant(
    of: find.byType(EventPages),
    matching: find.byType(Scrollable),
  );
  final position = tester.state<ScrollableState>(page.first).position;
  position.jumpTo(0);
  await tester.pumpAndSettle();
  final top = tester.getTopLeft(find.byType(EventPages)).dy;
  final at = tester.getTopLeft(pageSwitch).dy;
  position.jumpTo((at - top).clamp(0.0, position.maxScrollExtent));
  await tester.pumpAndSettle();
}

/// The scroll of the page showing.
Finder get _pageScroll => find.descendant(
  of: find.byType(EventPages),
  matching: find.byType(Scrollable),
);

/// The event's name in the heading, not the one the folded bar carries.
Finder get _name => find.descendant(
  of: find.byType(EventPages),
  matching: find.text('Bonfire night'),
);

Finder _inCard(Finder finder) => find.descendant(
  of: onEvent(find.byType(EventPhotosStatus)),
  matching: finder,
);

void main() {
  setUpAll(loadRoboto);

  for (final phone in [smallestPhone, everydayPhone, largestPhone]) {
    for (final scale in phoneTextScales) {
      final where = 'on the ${phone.name} at ${scale}x text';

      testWidgets(
        'V2PhotosFailed: the line, Collage, Add, the card and Try again; '
        'and the switch: nothing is clipped $where',
        (tester) async {
          final (world, id) = photosWorld(
            photos: (id) => photosFrom(id, 3, [sam, alex]),
          );
          await pumpPhotos(
            tester,
            world,
            phone: phone,
            textScale: scale,
            picker: FakePhotoPicker()
              ..several = [testPhotoBytes, testPhotoBytes],
            ids: ['k1', 'n1', 'k2', 'n2'],
          );
          await openEventPhotos(tester, id);
          expect(tester.takeException(), isNull);
          final store = storeOf(tester);
          store.fails['start n1'] = [EventPhotoFailureKind.refused];
          store.fails['start n2'] = [EventPhotoFailureKind.refused];

          await expectReachable(
            tester,
            onEvent(find.text('3 photos from Sam and you')),
            tappable: false,
          );
          await expectReachable(tester, collageButton, whole: true);
          await expectReachable(tester, addButton, whole: true);
          await tester.tap(addButton);
          await tester.pumpAndSettle();
          await tester.ensureVisible(find.text(strings.photosEventChoose));
          await tester.pumpAndSettle();
          await tester.tap(find.text(strings.photosEventChoose));
          await tester.pumpAndSettle();
          expect(tester.takeException(), isNull);

          await expectReachable(
            tester,
            _inCard(find.text(strings.photosEventFailed(2))),
            tappable: false,
          );
          await expectReachable(
            tester,
            _inCard(find.text(strings.photosEventFailedNote(2))),
            tappable: false,
          );
          await expectReachable(
            tester,
            _inCard(
              find.byWidgetPredicate(
                (widget) =>
                    widget is AppButton &&
                    widget.label == strings.photosEventTryAgain,
              ),
            ),
            whole: true,
          );
          await expectReachable(tester, addButton, whole: true);
          // The photos start under the card: scrolled to, as a friend would.
          final firstTile = onEvent(
            find.byWidgetPredicate(
              (widget) =>
                  widget is EventPhotoEntryTile && widget.entry.key == 'u:k2',
            ),
          );
          await tester.scrollUntilVisible(
            firstTile,
            100,
            scrollable: _pageScroll.first,
          );
          await expectReachable(tester, firstTile);
          expectNoBrokenWords(tester, within: find.byType(EventScreen));

          // The heading, at the top of what scrolls.
          await expectReachable(tester, _name, tappable: false);
          // And the switch, both ways.
          await _bringSwitchUp(tester);
          await expectReachable(
            tester,
            switchHalf(strings.photosEventDetails),
            whole: true,
          );
          await expectReachable(
            tester,
            switchHalf(strings.photosEventPageCount(3)),
            whole: true,
          );
          await tester.tap(switchHalf(strings.photosEventDetails));
          await tester.pumpAndSettle();
          expectOnDetails(tester);
          expectNoBrokenWords(tester, within: find.byType(EventScreen));
          await _bringSwitchUp(tester);
          await tester.tap(switchHalf(strings.photosEventPageCount(3)));
          await tester.pumpAndSettle();
          expectOnPhotos(tester);
          expect(tester.takeException(), isNull);
        },
      );

      testWidgets('V2PhotosEmpty and V2PhotosAdd: the words, Add photos '
          'and the sheet’s two choices: nothing is clipped $where', (
        tester,
      ) async {
        final (world, id) = photosWorld();
        await pumpPhotos(tester, world, phone: phone, textScale: scale);
        await openEventPhotos(tester, id);
        expect(tester.takeException(), isNull);

        final empty = onEvent(find.byType(EventPhotosEmpty));
        await expectReachable(
          tester,
          find.descendant(
            of: empty,
            matching: find.text(strings.photosEventEmptyTitle),
          ),
          tappable: false,
        );
        await expectReachable(
          tester,
          find.descendant(
            of: empty,
            matching: find.text(strings.photosEventEmptyPast),
          ),
          tappable: false,
        );
        final add = pageButton(strings.photosEventAddPhotos);
        await expectReachable(tester, add, whole: true);
        expectNoBrokenWords(tester, within: find.byType(EventScreen));

        await tester.tap(add);
        await tester.pumpAndSettle();
        expect(tester.takeException(), isNull);
        final sheet = find.byType(AppSheetPanel);
        for (final words in [
          strings.photosEventAddPhotos,
          strings.photosEventSheetLine('Bonfire night'),
          strings.photosEventChoose,
          strings.photosEventChooseNote(20),
          strings.photosEventTake,
        ]) {
          await expectReachable(
            tester,
            find.descendant(of: sheet, matching: find.text(words)),
            tappable: false,
          );
        }
        expectNoBrokenWords(tester, within: sheet);
        expect(tester.takeException(), isNull);
      });

      testWidgets('V2PhotosError and V2PhotosScrolled: the words and Try '
          'again, then the folded bar: nothing is clipped $where', (
        tester,
      ) async {
        final (world, id) = photosWorld(
          photos: (id) => photosFrom(id, 60, [sam, jordan, riley]),
        );
        final photos = SlowEventPhotos(world.photos)
          ..photosFailure = EventPhotoFailureKind.offline;
        await pumpPhotos(
          tester,
          world,
          photos: photos,
          phone: phone,
          textScale: scale,
        );
        await openEventPhotos(tester, id);
        expect(tester.takeException(), isNull);

        final error = onEvent(find.byType(EventPhotosError));
        await expectReachable(
          tester,
          find.descendant(
            of: error,
            matching: find.text(strings.photosEventErrorTitle),
          ),
          tappable: false,
        );
        await expectReachable(
          tester,
          find.descendant(
            of: error,
            matching: find.text(strings.photosEventErrorMessage),
          ),
          tappable: false,
        );
        final again = pageButton(strings.photosEventTryAgain);
        await expectReachable(tester, again, whole: true);
        expectNoBrokenWords(tester, within: find.byType(EventScreen));

        photos.photosFailure = null;
        await tester.tap(again);
        await tester.pumpAndSettle();
        // The page stays where Try again was: back up to its line.
        tester.state<ScrollableState>(_pageScroll.first).position.jumpTo(0);
        await tester.pumpAndSettle();
        await expectReachable(
          tester,
          onEvent(find.text('60 photos from 3 people')),
          tappable: false,
        );

        // Far down, the bar carries the event's name and the +.
        final position = tester
            .state<ScrollableState>(
              find
                  .descendant(of: photosPage, matching: find.byType(Scrollable))
                  .first,
            )
            .position;
        position.jumpTo(position.maxScrollExtent);
        await tester.pumpAndSettle();
        expect(pagesOf(tester).folded.value, isTrue);
        final bar = onEvent(find.byType(EventPagesBar));
        await expectReachable(
          tester,
          find.descendant(of: bar, matching: find.text('Bonfire night')),
          tappable: false,
        );
        await expectReachable(
          tester,
          find.descendant(
            of: bar,
            matching: find.byWidgetPredicate(
              (widget) =>
                  widget is AppIconButton &&
                  widget.semanticLabel == strings.photosEventAddPhotos,
            ),
          ),
          whole: true,
        );
        expectNoBrokenWords(tester, within: bar);
        expect(tester.takeException(), isNull);
      });

      testWidgets('V2PhotosScrolled with a long name: every word of it is '
          'whole in the folded bar, and the buttons can be tapped $where', (
        tester,
      ) async {
        const long =
            'Saturday Morning Pancake Supper Club Annual Holiday Bash!!!!';
        final (world, id) = photosWorld(
          title: long,
          photos: (id) => photosFrom(id, 60, [sam, jordan, riley]),
        );
        await pumpPhotos(tester, world, phone: phone, textScale: scale);
        await openEventPhotos(tester, id);
        final position = tester
            .state<ScrollableState>(_pageScroll.first)
            .position;
        position.jumpTo(position.maxScrollExtent);
        await tester.pumpAndSettle();
        expect(pagesOf(tester).folded.value, isTrue);

        final bar = onEvent(find.byType(EventPagesBar));
        final name = find.descendant(of: bar, matching: find.text(long));
        // Cut after two lines, as a bar's name is: the heading has it all.
        expect(name, findsOneWidget);
        final nameBox = tester.getRect(name);
        expect(
          tester.getRect(bar).expandToInclude(nameBox),
          tester.getRect(bar),
        );
        expectNoBrokenWords(tester, within: bar);
        // Beside the buttons, or under them: never over one.
        for (final button
            in find
                .descendant(of: bar, matching: find.byType(AppIconButton))
                .evaluate()) {
          final box = tester.getRect(
            find.byElementPredicate((e) => e == button),
          );
          expect(nameBox.overlaps(box), isFalse);
        }
        await expectReachable(
          tester,
          find.descendant(
            of: bar,
            matching: find.byWidgetPredicate(
              (widget) =>
                  widget is AppIconButton &&
                  widget.semanticLabel == strings.photosEventAddPhotos,
            ),
          ),
          whole: true,
        );
        expect(tester.takeException(), isNull);
      });
    }
  }
}
