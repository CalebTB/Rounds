// The headcount on fakes (Chat piece 2, Part D): The Usuals' crew chat as
// Casey reads it, with Riley's "Lake day Saturday?" for Sat, Dec 19.
import 'package:flutter_test/flutter_test.dart';
import 'package:rounds/core/auth/stand_in/test_people.dart';
import 'package:rounds/core/clock/calendar_day.dart';
import 'package:rounds/core/widgets/widgets.dart';
import 'package:rounds/features/chat/chat_message.dart';
import 'package:rounds/features/headcount/headcount.dart';

import '../chat/chat_test_kit.dart';
import '../chat/crew_chat_kit.dart';

final casey = testPeople[4];
final morgan = testPeople[5];

/// The question every test asks.
const lakeDay = 'Lake day Saturday?';

/// Sat, Dec 19.
const dec19 = CalendarDay(2026, 12, 19);

/// The Usuals' seven, Casey on this phone.
ChatWorld headcountWorld({TestPerson? me}) => ChatWorld(me ?? casey);

extension HeadcountWorld on ChatWorld {
  /// [asker]'s headcount in the crew chat at 11:43 AM, with [answered].
  ChatMessage askLakeDay({
    TestPerson? asker,
    Map<TestPerson, HeadcountAnswer> answered = const {},
    String id = 'h1',
    DateTime? closedAt,
    String? eventId,
    CalendarDay? day = dec19,
  }) => headcounts.add(
    groupId: groupId,
    askerId: (asker ?? riley).id,
    question: lakeDay,
    sentAt: central(11, 28, 11, 43),
    id: id,
    day: day,
    answered: {for (final entry in answered.entries) entry.key.id: entry.value},
    closedAt: closedAt,
    eventId: eventId,
  );
}

/// The headcount's row for [label] ("In", "Maybe" or "Out").
Finder choice(String label) => inChat(
  find.byWidgetPredicate(
    (widget) => widget is ChatCardChoice && widget.label == label,
  ),
);

/// That row as it shows now.
ChatCardChoice choiceNow(WidgetTester tester, String label) =>
    tester.widget<ChatCardChoice>(choice(label));

/// Taps [label]'s row and lets the answer land.
Future<void> tapChoice(WidgetTester tester, String label) async {
  await tester.ensureVisible(choice(label));
  await tester.tap(choice(label));
  await tester.pumpAndSettle();
}

/// Opens the crew chat on Casey's phone.
Future<void> openHeadcountChat(WidgetTester tester, ChatWorld world) =>
    world.openCrewChat(tester);
