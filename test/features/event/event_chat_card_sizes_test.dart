// The Chat card and the past event's chat note hold on the smallest, an
// everyday and the largest phone, at 1x, 2x and 3.1x text (decision 28):
// the heading and the count whole, the last message on its one line
// ending in "…", the notes whole, and no word broken.
import 'package:flutter/rendering.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:rounds/core/clock/calendar_day.dart';
import 'package:rounds/core/clock/clock_time.dart';
import 'package:rounds/features/event/event_chat_card.dart';
import 'package:rounds/features/event/event_screen.dart';
import 'package:rounds/features/events/event_start.dart';

import '../../support/app_harness.dart';
import '../../support/one_line_words.dart';
import '../../support/real_font.dart';
import '../../support/reachable.dart';
import 'event_test_kit.dart';

const longMessage =
    'Can anyone give me a ride from the east side? I will be leaving work '
    'late and the buses stop running at nine on a holiday.';

/// [finder] inside the Chat card.
Finder onCard(Finder finder) =>
    find.descendant(of: onEvent(find.byType(EventChatCard)), matching: finder);

void main() {
  setUpAll(loadRoboto);

  for (final phone in [smallestPhone, everydayPhone, largestPhone]) {
    for (final scale in phoneTextScales) {
      final where = 'on the ${phone.name} at ${scale}x text';

      testWidgets('the Chat card with a long message and 12 new: nothing is '
          'clipped $where', (tester) async {
        final world = EventWorld(alex);
        final id = world.friendsgiving();
        for (var i = 0; i < 11; i++) {
          world.chat.addText(id, authorId: jordan.id, body: 'On my way');
        }
        world.chat.addText(id, authorId: morgan.id, body: longMessage);
        await world.pump(tester, phone: phone, textScale: scale);
        await openEvent(tester, id);

        // The card is reached by its heading: its line is cut on purpose.
        for (final words in [strings.chatCardTitle, '12']) {
          await expectReachable(
            tester,
            onCard(find.text(words)),
            tappable: false,
          );
        }
        // The last message is one line, cut with "…" when it is longer.
        final line = tester.renderObject<RenderParagraph>(
          find.descendant(
            of: onCard(find.text(strings.chatCardLast('Morgan', longMessage))),
            matching: find.byType(RichText),
          ),
        );
        expect(line.maxLines, 1);
        expect(line.didExceedMaxLines, isTrue);
        final card = tester.getRect(onEvent(find.byType(EventChatCard)));
        final lineBox = tester.getRect(
          onCard(find.text(strings.chatCardLast('Morgan', longMessage))),
        );
        expect(
          lineBox.left >= card.left && lineBox.right <= card.right,
          isTrue,
        );
        // Its line is cut with "…" by design: no word inside it is.
        expectNoBrokenWordsWithEllipses(
          tester,
          within: onEvent(find.byType(EventChatCard)),
        );
        expect(tester.takeException(), isNull);
      });

      testWidgets('the past event\'s countdown and cleared note: nothing is '
          'clipped $where', (tester) async {
        final world = EventWorld(alex);
        StartsAt noonOn(int day) => StartsAt(
          zone.momentAt(CalendarDay(2026, 11, day), const ClockTime(12, 0)),
        );
        final counting = world.friendsgiving(
          title: 'Bonfire night',
          start: noonOn(25),
        );
        final cleared = world.friendsgiving(
          title: 'Bonfire night',
          start: noonOn(20),
        );
        await world.pump(tester, phone: phone, textScale: scale);

        await openEvent(tester, counting);
        await expectReachable(
          tester,
          onEvent(find.text(strings.chatClearsIn(4))),
          tappable: false,
        );
        await expectReachable(tester, onEvent(find.byType(EventChatCard)));
        await expectReachable(
          tester,
          onCard(find.text(strings.chatCardEmpty)),
          tappable: false,
        );
        expectNoBrokenWords(tester, within: find.byType(EventScreen));

        await openEvent(tester, cleared);
        await expectReachable(
          tester,
          onEvent(
            find.text(
              strings.pastEventChatCleared(DateTime.utc(2026, 11, 27), 7),
            ),
          ),
          tappable: false,
        );
        expectNoBrokenWords(tester, within: find.byType(EventScreen));
        expect(tester.takeException(), isNull);
      });
    }
  }
}
