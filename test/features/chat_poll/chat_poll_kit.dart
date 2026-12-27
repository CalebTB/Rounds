// Polls on fakes (Chat piece 2, Part E): Friendsgiving's chat, and The
// Usuals' crew chat, as Casey reads them, with "Which pie?" and its
// Pumpkin, Pecan and Apple.
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart' show EditableText;
import 'package:rounds/core/auth/stand_in/test_people.dart';
import 'package:rounds/core/widgets/widgets.dart';
import 'package:rounds/features/chat/chat_add_button.dart';
import 'package:rounds/features/chat/chat_message.dart';
import 'package:rounds/features/chat_poll/chat_poll_sheet.dart';

import '../chat/chat_test_kit.dart';

final casey = testPeople[4];
final morgan = testPeople[5];

/// The question every test asks.
const whichPie = 'Which pie?';

/// Its choices, in order.
const pies = ['Pumpkin', 'Pecan', 'Apple'];

/// The twelve pies of a long poll, as V2PollAskTwelve and V2PollCardTwelve
/// have them (limits-1).
const twelvePies = [
  ...pies,
  'Cherry',
  'Key lime',
  'Sweet potato',
  'Chocolate cream',
  'Blueberry',
  'Lemon meringue',
  'Banana cream',
  'Peach',
  'Rhubarb',
];

/// The Usuals' seven, Casey on this phone.
ChatWorld pollWorld({TestPerson? me}) => ChatWorld(me ?? casey);

extension PollWorld on ChatWorld {
  /// [asker]'s "Which pie?" in [room] at 11:50 AM, with [voted]: who
  /// picked each pie.
  ChatMessage askWhichPie(
    ChatRoom room, {
    TestPerson? asker,
    Map<String, List<TestPerson>> voted = const {},
    bool many = false,
    String id = 'p1',
    DateTime? closedAt,
  }) => chatPolls.add(
    room: room,
    askerId: (asker ?? riley).id,
    question: whichPie,
    choices: pies,
    sentAt: central(11, 28, 11, 50),
    id: id,
    many: many,
    voted: {
      for (final MapEntry(key: label, value: people) in voted.entries)
        label: [for (final person in people) person.id],
    },
    closedAt: closedAt,
  );
}

/// The poll's choice [label].
Finder pollChoice(String label) => inChat(
  find.byWidgetPredicate(
    (widget) => widget is ChatCardChoice && widget.label == label,
  ),
);

/// That choice as it shows now.
ChatCardChoice pollChoiceNow(WidgetTester tester, String label) =>
    tester.widget<ChatCardChoice>(pollChoice(label));

/// Taps [label] and lets the vote land.
Future<void> tapPollChoice(WidgetTester tester, String label) async {
  await tester.ensureVisible(pollChoice(label));
  await tester.tap(pollChoice(label));
  await tester.pumpAndSettle();
}

Finder get addButton => inChat(find.byType(ChatAddButton));

/// Opens the + menu and taps Poll, and New poll rises.
Future<void> openNewPoll(WidgetTester tester) async {
  await tester.tap(addButton);
  await tester.pumpAndSettle();
  await tester.tap(find.bySemanticsLabel('Poll'));
  await tester.pumpAndSettle();
}

/// New poll's fields: the question, then each choice.
Finder get pollFields => find.descendant(
  of: find.byType(ChatPollSheet),
  matching: find.byType(EditableText),
);

/// New poll's Send poll.
AppButton sendPollButton(WidgetTester tester) => tester.widget<AppButton>(
  find.descendant(
    of: find.byType(ChatPollSheet),
    matching: find.byType(AppButton),
  ),
);

/// Types [question] and [choices] into New poll, adding rows as needed.
Future<void> fillPoll(
  WidgetTester tester,
  String question,
  List<String> choices,
) async {
  await tester.enterText(pollFields.at(0), question);
  for (var i = 0; i < choices.length; i++) {
    if (i >= 2) {
      await tester.ensureVisible(find.text('Add a choice'));
      await tester.tap(find.text('Add a choice'));
      await tester.pumpAndSettle();
    }
    await tester.enterText(pollFields.at(i + 1), choices[i]);
  }
  await tester.pump();
}

/// Taps Send poll and lets the card land.
Future<void> sendPoll(WidgetTester tester) async {
  await tester.ensureVisible(find.text('Send poll'));
  await tester.tap(find.text('Send poll'));
  await tester.pumpAndSettle();
}
