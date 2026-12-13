// Chat piece 1 · Mentions (Done when 9): @ lists only the matching people
// of the chat, a picked name is sent as a mention, and a mentioned name
// shows in the bubble as V2ChatMention draws it.
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:rounds/core/theme/theme.dart';
import 'package:rounds/features/chat/chat_bubble.dart';
import 'package:rounds/features/chat/chat_mention_draft.dart';
import 'package:rounds/features/chat/chat_mention_list.dart';
import 'package:rounds/features/events/rsvp_response.dart';

import '../../support/app_harness.dart';
import 'chat_replies_kit.dart';
import 'chat_test_kit.dart';

Finder get mentionList => inChat(find.byType(ChatMentionList));

/// The names the @ list offers, top to bottom.
List<String> offered(WidgetTester tester) => [
  for (final element
      in find
          .descendant(
            of: mentionList,
            matching: find.byWidgetPredicate(
              (widget) =>
                  widget is Text &&
                  widget.style?.fontSize == AppTextStyles.bodyStrong.fontSize &&
                  widget.style?.fontWeight ==
                      AppTextStyles.bodyStrong.fontWeight,
            ),
          )
          .evaluate())
    (element.widget as Text).data!,
];

/// The span reading [words] in the bubble of the message that has it.
TextSpan spanOf(WidgetTester tester, String words) {
  final rich = tester.widget<RichText>(
    find
        .descendant(
          of: inChat(find.byType(ChatBubble)),
          matching: find.byWidgetPredicate(
            (widget) =>
                widget is RichText && widget.text.toPlainText().contains(words),
          ),
        )
        .first,
  );
  TextSpan? found;
  rich.text.visitChildren((span) {
    if (span is TextSpan && span.text == words) found = span;
    return found == null;
  });
  return found!;
}

void main() {
  group('the @ list', () {
    testWidgets('offers the chat\'s people but you, going first, each with '
        'their answer', (tester) async {
      final world = ChatWorld(sam, members: [sam, jordan, alex, riley]);
      final id = world.friendsgiving();
      world.events.putAnswer(id, riley.id, RsvpResponse.going);
      world.events.putAnswer(id, alex.id, RsvpResponse.no);
      await world.open(tester, id);

      await type(tester, 'Thanks @');

      final names = offered(tester);
      expect(names, ['Riley', 'Jordan', 'Alex']);
      expect(
        find.descendant(
          of: mentionList,
          matching: find.text(strings.chatMentionGoing),
        ),
        findsOne,
      );
      expect(
        find.descendant(
          of: mentionList,
          matching: find.text(strings.chatMentionCantGo),
        ),
        findsOne,
      );
    });

    testWidgets('lists only the names that start with what is typed, and '
        'nothing when none do', (tester) async {
      final world = ChatWorld(sam);
      final id = world.friendsgiving();
      await world.open(tester, id);

      await type(tester, 'Thanks @ri');
      expect(offered(tester), ['Riley']);

      await type(tester, 'Thanks @Zo');
      expect(mentionList, findsNothing);

      await type(tester, 'mail@ri');
      expect(mentionList, findsNothing);

      await type(tester, 'Thanks @Riley and');
      expect(mentionList, findsNothing);
    });

    testWidgets('picking a name puts it in, and the message sent carries the '
        'mention', (tester) async {
      final world = ChatWorld(sam);
      final id = world.friendsgiving();
      await world.open(tester, id);

      await type(tester, 'Thanks @Ri');
      await tester.tap(
        find.descendant(of: mentionList, matching: find.text('Riley')),
      );
      await tester.pump();
      expect(draft(tester), 'Thanks @Riley ');
      expect(mentionList, findsNothing);

      await type(tester, '${draft(tester)}for the seat');
      await tapSend(tester);

      final sent = world.chat.sends.single;
      expect(sent.body, 'Thanks @Riley for the seat');
      expect(sent.mentions, [riley.id]);
    });

    testWidgets('a picked name taken out again is no mention', (tester) async {
      final world = ChatWorld(sam);
      final id = world.friendsgiving();
      await world.open(tester, id);

      await type(tester, '@');
      await tester.tap(
        find.descendant(of: mentionList, matching: find.text('Jordan')),
      );
      await tester.pump();
      await type(tester, 'Never mind');
      await tapSend(tester);

      expect(world.chat.sends.single.mentions, isEmpty);
    });
  });

  testWidgets('a mentioned name shows in coral-ink in a friend\'s bubble and '
      'on-plum in yours, in body-strong', (tester) async {
    final world = ChatWorld(sam);
    final id = world.friendsgiving();
    world.chat.addText(
      id,
      authorId: jordan.id,
      body: '@Riley I saved you the corner seat.',
      sentAt: central(11, 28, 11),
      mentions: [riley.id],
    );
    world.chat.addText(
      id,
      authorId: sam.id,
      body: 'Ask @Alex too',
      sentAt: central(11, 28, 11, 1),
      mentions: [alex.id],
    );
    await world.open(tester, id);

    final friends = spanOf(tester, '@Riley');
    expect(friends.style?.color, AppColors.light.coralInk);
    expect(friends.style?.fontWeight, AppTextStyles.bodyStrong.fontWeight);
    final mine = spanOf(tester, '@Alex');
    expect(mine.style?.color, AppColors.light.onPlum);
    expect(mine.style?.fontWeight, AppTextStyles.bodyStrong.fontWeight);
  });

  testWidgets('the @ list holds at the largest text on a small phone', (
    tester,
  ) async {
    final world = ChatWorld(sam);
    final id = world.friendsgiving();
    await world.open(
      tester,
      id,
      phone: smallestPhone,
      textScale: largestTextScale,
    );
    await type(tester, '@');
    expect(tester.takeException(), isNull);
    expect(mentionList, findsOneWidget);
  });

  group('the draft', () {
    TextEditingValue at(String text) => TextEditingValue(
      text: text,
      selection: TextSelection.collapsed(offset: text.length),
    );

    test('finds the @ being typed only at a word\'s start', () {
      expect(chatMentionQueryOf(at('Hi @Ri')), (start: 3, typed: 'Ri'));
      expect(chatMentionQueryOf(at('@')), (start: 0, typed: ''));
      expect(chatMentionQueryOf(at('mail@ri')), isNull);
      expect(chatMentionQueryOf(at('@Ri ')), isNull);
    });

    test('finds each mention whole', () {
      expect(chatMentionRanges('Hi @Riley, and @Rileys', ['Riley']), [
        (start: 3, end: 9),
      ]);
      expect(chatMentionRanges('no@Riley', ['Riley']), isEmpty);
    });
  });
}
