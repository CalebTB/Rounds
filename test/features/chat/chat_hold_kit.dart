// What the hold menu's and reactions' tests share (chat piece 1): the
// boards' Friendsgiving chat with Jordan's message and Sam's own, finders
// for the hold menu, its reaction row and actions, and the badges under a
// message, and the steps a friend takes: hold, double tap, pick.
import 'package:flutter/gestures.dart' show kDoubleTapMinTime;
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:rounds/core/widgets/widgets.dart';
import 'package:rounds/features/chat/chat_held_message.dart';
import 'package:rounds/features/chat/chat_hold_actions.dart';
import 'package:rounds/features/chat/chat_hold_menu.dart';
import 'package:rounds/features/chat/chat_message.dart';
import 'package:rounds/features/chat/chat_reaction_art.dart';
import 'package:rounds/features/chat/chat_reaction_badges.dart';
import 'package:rounds/features/chat/chat_reaction_row.dart';

import '../../support/app_harness.dart';
import 'chat_test_kit.dart';

/// Jordan's message and Sam's, as V2ChatHold and V2ChatHoldOwn have them.
const friendsWords = 'anyone doing green beans?';
const ownWords = 'I can. Pick you up at 4:30.';

/// A long message, for the sizes tests.
const longWords =
    'Can anyone give me a ride from the east side? I will be leaving '
    'work late and the buses stop running at nine on a holiday.';

/// Friendsgiving's chat with Sam signed in: Jordan's message, then Sam's.
class HoldWorld {
  HoldWorld({String friendsBody = friendsWords, String ownBody = ownWords})
    : world = ChatWorld(sam) {
    id = world.friendsgiving();
    friends = world.say(id, jordan, friendsBody, central(11, 28, 11, 40));
    own = world.say(id, sam, ownBody, central(11, 28, 11, 45));
  }

  final ChatWorld world;
  late final String id;
  late final ChatMessage friends;
  late final ChatMessage own;

  /// Opens the chat on [phone] at [textScale].
  Future<void> open(
    WidgetTester tester, {
    Phone phone = everydayPhone,
    double textScale = 1,
  }) => world.open(tester, id, phone: phone, textScale: textScale);
}

/// [words]' bubble in the thread.
Finder bubbleOf(String words) => inChat(find.text(words));

/// The hold menu, wherever it shows.
Finder get holdMenu => find.byType(ChatHoldMenu);

/// [label] among the hold menu's actions.
Finder holdItem(String label) => find.descendant(
  of: find.byType(ChatHoldActions),
  matching: find.text(label),
);

/// [reaction]'s button in the hold menu's row.
Finder reactionButton(ChatReaction reaction) => find.ancestor(
  of: find.descendant(
    of: find.byType(ChatReactionRow),
    matching: _art(reaction),
  ),
  matching: find.byType(Pressable),
);

/// [reaction]'s badge under [words]' message.
Finder badgeOf(String words, ChatReaction reaction) => find.ancestor(
  of: find.descendant(of: badgesOf(words), matching: _art(reaction)),
  matching: find.byType(Pressable),
);

/// The badges under [words]' message.
Finder badgesOf(String words) => find.descendant(
  of: find.ancestor(
    of: bubbleOf(words),
    matching: find.byType(ChatHeldMessage),
  ),
  matching: find.byType(ChatReactionBadges),
);

/// The words on [reaction]'s badge under [words]' message, or null when
/// it shows no count.
String? badgeCount(WidgetTester tester, String words, ChatReaction reaction) {
  final texts = find.descendant(
    of: badgeOf(words, reaction),
    matching: find.byType(Text),
  );
  if (texts.evaluate().isEmpty) return null;
  return tester.widgetList<Text>(texts).last.data;
}

Finder _art(ChatReaction reaction) => find.byWidgetPredicate(
  (widget) => widget is ChatReactionArt && widget.reaction == reaction,
);

/// Holds [words]' bubble until the hold menu opens.
Future<void> holdOn(WidgetTester tester, String words) async {
  await tester.longPress(bubbleOf(words));
  await tester.pumpAndSettle();
}

/// Double taps [words]' bubble.
Future<void> doubleTap(WidgetTester tester, String words) async {
  final bubble = bubbleOf(words);
  await tester.tap(bubble);
  await tester.pump(kDoubleTapMinTime);
  await tester.tap(bubble);
  await tester.pumpAndSettle();
}

/// Holds [words]' bubble and picks [reaction] in the hold row.
Future<void> react(
  WidgetTester tester,
  String words,
  ChatReaction reaction,
) async {
  await holdOn(tester, words);
  await tester.tap(reactionButton(reaction));
  await tester.pumpAndSettle();
}

/// The button labelled [label] in the open sheet.
Finder sheetButton(String label) => find.widgetWithText(AppButton, label).first;

/// What reached the phone's clipboard, and every haptic asked for.
class PhoneChannel {
  PhoneChannel(WidgetTester tester) {
    tester.binding.defaultBinaryMessenger.setMockMethodCallHandler(
      SystemChannels.platform,
      (call) async {
        if (call.method == 'Clipboard.setData') {
          copied.add((call.arguments as Map)['text'] as String);
        }
        if (call.method == 'HapticFeedback.vibrate') {
          haptics.add(call.arguments as String);
        }
        return null;
      },
    );
    addTearDown(
      () => tester.binding.defaultBinaryMessenger.setMockMethodCallHandler(
        SystemChannels.platform,
        null,
      ),
    );
  }

  final copied = <String>[];
  final haptics = <String>[];
}
