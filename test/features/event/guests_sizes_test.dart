// This batch's parts hold on the smallest, an everyday and the largest
// phone, at 1x, 2x and 3.1x text (decision 28): the guest list with long
// names and a long list, the host's with Nudge and Nudged, its skeleton,
// "Bringing anyone?" at its most guests, and a member's More menu. No word breaks unless it is wider than
// its whole box, and nothing is cut short.
import 'dart:async';

import 'package:flutter/rendering.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:rounds/core/theme/theme.dart';
import 'package:rounds/core/widgets/sheet/app_sheet_panel.dart';
import 'package:rounds/core/widgets/top_bar/top_bar_back.dart';
import 'package:rounds/core/widgets/widgets.dart';
import 'package:rounds/features/event/bringing_anyone.dart';
import 'package:rounds/features/event/event_screen.dart';
import 'package:rounds/features/event/guests_screen.dart';
import 'package:rounds/features/event/guests_skeleton.dart';
import 'package:rounds/features/events/rsvp_response.dart';
import 'package:rounds/features/nudge/nudge_kind.dart';

import '../../support/app_harness.dart';
import '../../support/one_line_words.dart';
import '../../support/real_font.dart';
import '../../support/reachable.dart';
import 'event_sizes_test.dart' show sheetRoom, widerThanTheirBox;
import 'event_test_kit.dart';

/// Names as long as a first name can be, and more than a screen of them.
const longNames = [
  'Maximiliana Wolfeschlegelstein',
  'Bartholomew Featherstonehaugh',
  'Anastasiya Konstantinopolskaya',
  'Christopher-Alexander Montague',
  'Guinevere Throckmorton-Smythe',
  'Leopoldina Vanderhoeven-Ruiz',
  'Evangelina Abernathy-Whitlock',
  'Sebastiano Castelnuovo-Tedesco',
];

/// The most room a guest row ever gives its name: the screen less its
/// `space-4` margins, the row's `space-4` sides, the face and its
/// `space-3` gap.
double rowRoom(Phone phone) =>
    phone.size.width -
    AppSpacing.space4 * 4 -
    AppSizes.avatarSm -
    AppSpacing.space3;

/// The names on screen cut inside their widest word where that word, as
/// drawn, with the "…" after it, is wider than [rowRoom]: no layout could
/// keep it whole. Any other cut fails `expectNoBrokenWordsWithEllipses`.
Set<String> namesWiderThanARow(WidgetTester tester, Phone phone) {
  final wider = <String>{};
  for (final paragraph in tester.renderObjectList<RenderParagraph>(
    onGuests(find.byType(RichText)),
  )) {
    final text = paragraph.text.toPlainText();
    if (!longNames.contains(text)) continue;
    final painter = TextPainter(
      text: paragraph.text,
      textDirection: paragraph.textDirection,
      textScaler: paragraph.textScaler,
    )..layout();
    // The "…" a cut line ends in takes room after the word too.
    final ellipsis = TextPainter(
      text: TextSpan(text: '…', style: paragraph.text.style),
      textDirection: paragraph.textDirection,
      textScaler: paragraph.textScaler,
    )..layout();
    final widest = painter.minIntrinsicWidth;
    // Cut inside its widest word, and that word with its "…" can't fit:
    // only then may it be.
    if (paragraph.size.width < widest - 0.01 &&
        widest + ellipsis.width > rowRoom(phone)) {
      wider.add(text);
    }
    painter.dispose();
    ellipsis.dispose();
  }
  return wider;
}

Finder onGuests(Finder finder) =>
    find.descendant(of: find.byType(GuestsScreen), matching: finder);

void main() {
  setUpAll(loadRoboto);

  for (final phone in [smallestPhone, everydayPhone, largestPhone]) {
    for (final scale in phoneTextScales) {
      final where = 'on the ${phone.name} at ${scale}x text';

      testWidgets('the guest list with long names and a long list: nothing '
          'is clipped $where', (tester) async {
        final world = EventWorld(alex);
        for (final name in longNames) {
          world.crew.addMember(world.groupId, name);
        }
        final id = world.friendsgiving(
          title: 'Friendsgiving potluck, games and a long walk by the lake',
        );
        world.events
          ..putAnswer(id, jordan.id, RsvpResponse.going, guests: 5)
          ..putAnswer(id, alex.id, RsvpResponse.going, guests: 2)
          ..putAnswer(id, longNames[0], RsvpResponse.going, guests: 1)
          ..putAnswer(id, longNames[1], RsvpResponse.maybe)
          ..putAnswer(id, longNames[2], RsvpResponse.no)
          ..putAnswer(id, longNames[3], RsvpResponse.going);
        await world.pump(tester, phone: phone, textScale: scale);
        await openEvent(tester, id);
        openGuestsOn(tester, id);
        await tester.pumpAndSettle();
        expect(tester.takeException(), isNull);

        await expectReachable(tester, onGuests(find.byType(TopBarBack)));
        for (final words in [
          strings.guestsTitle,
          strings.guestsCountsWithGuests(12, 8, 1, 9),
          'GOING · 12',
          'CAN’T GO · 1',
          strings.guestsLineTwo(strings.guestsHost, strings.guestsBringing(5)),
          strings.guestsBringing(2),
          strings.guestsInvited(0),
        ]) {
          await expectReachable(
            tester,
            onGuests(find.text(words)).first,
            tappable: false,
          );
        }
        // A name ends in "…" on one line by design (ListRow README). Only a
        // name with a word wider than a row's whole room for its words may
        // be cut inside that word.
        expectNoBrokenWordsWithEllipses(
          tester,
          within: find.byType(GuestsScreen),
          widerThanBox: namesWiderThanARow(tester, phone),
        );
        expect(tester.takeException(), isNull);
      });

      testWidgets('the host\'s list, Nudge and Nudged on long names: '
          'nothing is clipped $where', (tester) async {
        final world = EventWorld(jordan);
        for (final name in longNames.take(3)) {
          world.crew.addMember(world.groupId, name);
        }
        final id = world.friendsgiving();
        world.nudges.nudgedBefore.add((
          eventId: id,
          personId: longNames[1],
          kind: NudgeKind.rsvp,
        ));
        await world.pump(tester, phone: phone, textScale: scale);
        openGuestsOn(tester, id);
        await tester.pumpAndSettle();
        expect(tester.takeException(), isNull);

        for (final name in longNames.take(3)) {
          await expectReachable(
            tester,
            find.descendant(
              of: onGuests(find.widgetWithText(AppListRow, name)),
              matching: find.byType(NudgeButton),
            ),
            whole: true,
          );
        }
        expectNoBrokenWordsWithEllipses(
          tester,
          within: find.byType(GuestsScreen),
          widerThanBox: namesWiderThanARow(tester, phone),
        );
        expect(tester.takeException(), isNull);
      });

      testWidgets('the guest list\'s skeleton fits $where', (tester) async {
        final world = EventWorld(alex);
        final id = world.friendsgiving();
        final hold = world.events.eventHold = Completer();
        await world.pump(tester, phone: phone, textScale: scale);
        await tester.pumpAndSettle();
        openGuestsOn(tester, id);
        await tester.pump();
        await tester.pump(const Duration(seconds: 1));
        expect(onGuests(find.byType(GuestsSkeleton)), findsOneWidget);
        expect(tester.takeException(), isNull);
        hold.complete();
        await tester.pumpAndSettle();
      });

      testWidgets('"Bringing anyone?" at its most guests: nothing is '
          'clipped $where', (tester) async {
        final world = EventWorld(alex);
        final id = world.friendsgiving();
        world.events.putAnswer(id, alex.id, RsvpResponse.going, guests: 5);
        await world.pump(tester, phone: phone, textScale: scale);
        await openEvent(tester, id);
        final stepper = onEvent(find.byType(BringingAnyone));
        await expectReachable(tester, stepper, whole: true);
        await expectReachable(
          tester,
          find.descendant(
            of: stepper,
            matching: find.text(strings.eventBringingValue(5)),
          ),
        );
        for (final words in [
          strings.eventBringingAnyone,
          strings.eventBringingGuests(5),
          strings.eventDirections,
          strings.eventSeeAll,
        ]) {
          await expectReachable(tester, onEvent(find.text(words)));
        }
        expectNoBrokenWords(tester, within: find.byType(EventScreen));
        expect(tester.takeException(), isNull);
      });

      testWidgets('a member\'s More menu: nothing is clipped $where', (
        tester,
      ) async {
        final world = EventWorld(alex);
        final id = world.friendsgiving();
        await world.pump(tester, phone: phone, textScale: scale);
        await openEvent(tester, id);
        await tester.tap(moreButton);
        await tester.pumpAndSettle();
        final sheet = find.byType(AppSheetPanel);
        final heading = find.descendant(
          of: sheet,
          matching: find.text('Friendsgiving'),
        );
        final line = find.descendant(
          of: sheet,
          matching: find.text('Sat, Nov 28 · Hosted by Jordan'),
        );
        await expectReachable(tester, heading, tappable: false);
        await expectReachable(tester, line, tappable: false);
        await expectReachable(
          tester,
          find.text(strings.eventMenuAddToCalendar),
        );
        // As the host's menu: a header word wider than the sheet's room, as
        // "Friendsgiving" in headline at 3.1x on the smallest phone, is the
        // only one that may break (event_sizes_test.dart).
        expectNoBrokenWords(
          tester,
          within: sheet,
          widerThanBox: widerThanTheirBox(tester, {
            heading: sheetRoom(phone),
            line: sheetRoom(phone),
          }),
        );
        expect(tester.takeException(), isNull);
      });
    }
  }
}
