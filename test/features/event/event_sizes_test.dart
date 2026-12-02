// The event page and the host's menu hold on the smallest, an everyday and
// the largest phone, at 1x, 2x and 3.1x text, with Bold Text off and on
// (decision 28): every line readable, no word broken unless it is wider
// than its whole box, the RSVP and the buttons whole, nothing cut short.
// Words are checked on the page and its sheet only: the tab under the page
// is another screen's, with its own tests.
// With the longest words an event can have: a long title, place, address
// and note, and more people going than the faces show.
import 'dart:async';

import 'package:flutter/rendering.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:rounds/core/auth/stand_in/test_people.dart';
import 'package:rounds/core/theme/theme.dart';
import 'package:rounds/core/widgets/sheet/app_sheet_panel.dart';
import 'package:rounds/core/widgets/top_bar/top_bar_back.dart';
import 'package:rounds/core/widgets/widgets.dart';
import 'package:rounds/features/event/event_screen.dart';
import 'package:rounds/features/event/event_skeleton.dart';
import 'package:rounds/features/events/events_failure.dart';
import 'package:rounds/features/events/rsvp_response.dart';

import '../../support/app_harness.dart';
import '../../support/real_font.dart';
import '../../support/reachable.dart';
import 'event_test_kit.dart';

/// The longest words: each within the server's limits (decision 16).
const longTitle = 'Friendsgiving potluck, games and a long walk by the lake';
const longPlace = 'The big barn at the end of Old Mill Road, past the pond';
const longAddress =
    'Apartment 4B, 2140 North Maplewood Boulevard, Springfield Heights, '
    'Illinois 62704. Buzz twice, then come round the back by the garden '
    'gate.';
const longNote =
    'Doors at 5, food around 6. Bring a dish to share if you can, and a '
    'chair if you have a spare one. We will eat outside if the weather '
    'holds, so dress warm. Parking is on the street, and the side gate will '
    'be open. Text me if you get lost on the way, the last turn is easy to '
    'miss in the dark.';

/// The page's column: the screen less its `space-4` margins and the
/// details' `space-1` in from them.
double pageRoom(Phone phone) =>
    phone.size.width - AppSpacing.space4 * 2 - AppSpacing.space1 * 2;

/// A details line's words: the column less the icon and its gap.
double lineRoom(Phone phone) =>
    pageRoom(phone) - AppSizes.iconSm - AppSpacing.space3;

/// A sheet's header words: the panel less its `space-6` sides, the close
/// button's target and its gap.
double sheetRoom(Phone phone) =>
    phone.size.width -
    AppSpacing.space6 * 2 -
    AppSizes.tapMin -
    AppSpacing.space3;

/// The words among [rooms]' that hold a word wider than all the room they
/// could ever have, at this phone's size: those are the only words that
/// may break (`expectNoBrokenWords`). Each finder is one paragraph.
Set<String> widerThanTheirBox(WidgetTester tester, Map<Finder, double> rooms) {
  final wider = <String>{};
  for (final entry in rooms.entries) {
    for (final paragraph in tester.renderObjectList<RenderParagraph>(
      find.descendant(
        of: entry.key,
        matching: find.byType(RichText),
        matchRoot: true,
      ),
    )) {
      if (paragraph.getMinIntrinsicWidth(double.infinity) > entry.value) {
        wider.add(paragraph.text.toPlainText());
      }
    }
  }
  return wider;
}

/// Turns Bold Text on for the rest of the test when [bold].
void boldText(WidgetTester tester, {required bool bold}) {
  if (!bold) return;
  tester.platformDispatcher.accessibilityFeaturesTestValue =
      const FakeAccessibilityFeatures(boldText: true);
  addTearDown(tester.platformDispatcher.clearAccessibilityFeaturesTestValue);
}

/// The longest event, Jordan's, with five friends going and one maybe,
/// and [me]'s own answer, Going, so their face leads six circles.
({EventWorld world, String id}) longest(TestPerson me) {
  final world = EventWorld(me);
  final id = world.friendsgiving(
    title: longTitle,
    placeName: longPlace,
    address: longAddress,
    note: longNote,
  );
  world.answers(id, {
    for (final person in [sam, jordan, riley, casey, morgan])
      if (person != me) person: RsvpResponse.going,
    taylor: RsvpResponse.maybe,
    me: RsvpResponse.going,
  });
  return (world: world, id: id);
}

void main() {
  setUpAll(loadRoboto);

  for (final phone in [smallestPhone, everydayPhone, largestPhone]) {
    for (final scale in phoneTextScales) {
      for (final bold in [false, true]) {
        final where =
            'on the ${phone.name} at ${scale}x text'
            '${bold ? ', with Bold Text' : ''}';

        testWidgets('MvpEvent with the longest words: nothing is clipped '
            '$where', (tester) async {
          boldText(tester, bold: bold);
          final (:world, :id) = longest(alex);
          await world.pump(tester, phone: phone, textScale: scale);
          await openEvent(tester, id);
          expect(tester.takeException(), isNull);

          await expectReachable(tester, onEvent(find.byType(TopBarBack)));
          for (final words in [
            longTitle,
            'Sat, Nov 28 · 5 PM',
            longPlace,
            longAddress,
            strings.eventHostedBy('Jordan'),
            '“$longNote”',
            strings.eventWhosComing,
            strings.eventCounts(6, 1, 0),
          ]) {
            await expectReachable(
              tester,
              onEvent(find.text(words)),
              tappable: false,
            );
          }
          await expectReachable(
            tester,
            onEvent(find.byType(AppChoice<RsvpResponse>)),
            whole: true,
          );
          for (final label in [
            strings.eventRsvpGoing,
            strings.eventRsvpMaybe,
            strings.eventRsvpCantGo,
          ]) {
            await expectReachable(tester, onEvent(find.text(label)));
          }
          expect(faces(tester).first, 'Alex');
          expect(moreFaces(tester), strings.avatarStackMore(1));
          expectNoBrokenWords(
            tester,
            within: find.byType(EventScreen),
            // The title's widest word, "Friendsgiving" in title-1, shrinks
            // the title until it fits (OneWordFits), so it never breaks.
            widerThanBox: widerThanTheirBox(tester, {
              onEvent(find.text(longPlace)): lineRoom(phone),
              onEvent(find.text(longAddress)): lineRoom(phone),
              onEvent(find.text('“$longNote”')): pageRoom(phone),
            }),
          );
          expect(tester.takeException(), isNull);
        });

        testWidgets('MvpEvent\'s own words, and the board\'s one-word title '
            'whole on one line: nothing is clipped $where', (tester) async {
          boldText(tester, bold: bold);
          final world = EventWorld(alex);
          final id = world.friendsgiving();
          await world.pump(tester, phone: phone, textScale: scale);
          await openEvent(tester, id);

          final title = onEvent(find.text('Friendsgiving'));
          await expectReachable(tester, title, tappable: false);
          final paragraph = tester.renderObject<RenderParagraph>(
            find.descendant(of: title, matching: find.byType(RichText)),
          );
          expect(paragraph.didExceedMaxLines, isFalse);
          await expectReachable(
            tester,
            onEvent(find.text('214 Maple Street, Springfield')),
            tappable: false,
          );
          expectNoBrokenWords(
            tester,
            within: find.byType(EventScreen),
            widerThanBox: widerThanTheirBox(tester, {
              onEvent(find.text('214 Maple Street, Springfield')): lineRoom(
                phone,
              ),
              onEvent(find.text('Jordan’s place')): lineRoom(phone),
              onEvent(find.text('“Doors at 5, food around 6.”')): pageRoom(
                phone,
              ),
            }),
          );
          expect(tester.takeException(), isNull);
        });

        testWidgets('the host\'s page and More menu: nothing is clipped '
            '$where', (tester) async {
          boldText(tester, bold: bold);
          final (:world, :id) = longest(jordan);
          await world.pump(tester, phone: phone, textScale: scale);
          await openEvent(tester, id);

          await expectReachable(tester, moreButton, whole: true);
          await expectReachable(
            tester,
            onEvent(find.text(strings.eventYoureHosting)),
            tappable: false,
          );

          await tester.tap(moreButton);
          await tester.pumpAndSettle();
          expect(tester.takeException(), isNull);
          final sheet = find.byType(AppSheetPanel);
          final heading = find.descendant(
            of: sheet,
            matching: find.text(longTitle),
          );
          final line = find.descendant(
            of: sheet,
            matching: find.text('Sat, Nov 28 · You’re hosting'),
          );
          await expectReachable(tester, heading, tappable: false);
          await expectReachable(tester, line, tappable: false);
          // The stack, scrolled through: with Add expense (Sprint 10) its
          // four tiles are taller than the smallest phone at the largest
          // text, so the sheet scrolls. Every tile is what is tapped, each
          // reachable whole.
          await expectReachable(
            tester,
            find.byType(AppSheetActions),
            tappable: false,
          );
          for (final label in [
            strings.eventMenuEdit,
            strings.eventMenuAddToCalendar,
            strings.costsMenuAddExpense,
            strings.eventCancel,
          ]) {
            await expectReachable(tester, find.text(label));
          }
          expectNoBrokenWords(
            tester,
            within: sheet,
            // The title shrinks rather than break (`AppSheetPanel`); the
            // line under it may still hold a word wider than its room.
            widerThanBox: widerThanTheirBox(tester, {line: sheetRoom(phone)}),
          );
          expect(tester.takeException(), isNull);
        });

        testWidgets('couldn\'t load: nothing is clipped $where', (
          tester,
        ) async {
          boldText(tester, bold: bold);
          final world = EventWorld(alex);
          final id = world.friendsgiving();
          world.events.eventError = const EventsFailure(
            EventsProblem.unreachable,
          );
          await world.pump(tester, phone: phone, textScale: scale);
          await openEvent(tester, id);

          await expectReachable(
            tester,
            onEvent(find.text(strings.eventLoadFailedTitle)),
            tappable: false,
          );
          await expectReachable(
            tester,
            onEvent(find.text(strings.eventLoadFailedMessage)),
            tappable: false,
          );
          await expectReachable(
            tester,
            pageButton(strings.errorStateTryAgain),
            whole: true,
          );
          expectNoBrokenWords(tester, within: find.byType(EventScreen));
        });

        testWidgets('not found: nothing is clipped $where', (tester) async {
          boldText(tester, bold: bold);
          final world = EventWorld(alex);
          await world.pump(tester, phone: phone, textScale: scale);
          await openEvent(tester, 'no-such-event');

          await expectReachable(
            tester,
            onEvent(find.text(strings.eventNotFoundTitle)),
            tappable: false,
          );
          await expectReachable(
            tester,
            onEvent(find.text(strings.eventNotFoundMessage)),
            tappable: false,
          );
          await expectReachable(
            tester,
            pageButton(strings.eventNotFoundBack(strings.tabEvents)),
            whole: true,
          );
          expectNoBrokenWords(tester, within: find.byType(EventScreen));
        });

        testWidgets('loading: the skeleton fits $where', (tester) async {
          boldText(tester, bold: bold);
          final world = EventWorld(alex);
          final id = world.friendsgiving();
          await world.pump(tester, phone: phone, textScale: scale);
          world.events.eventHold = Completer();
          await openEvent(tester, id, settle: false);
          await tester.pump(LoadingTiming.quietFor);
          await tester.pump(AppDurations.durationBase);
          expect(tester.takeException(), isNull);
          expect(onEvent(find.byType(EventSkeleton)), findsOneWidget);
          expectNoBrokenWords(tester, within: find.byType(EventScreen));

          world.events.eventHold!.complete();
          await tester.pumpAndSettle();
        });
      }
    }
  }
}
