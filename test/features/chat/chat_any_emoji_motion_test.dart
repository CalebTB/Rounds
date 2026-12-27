// limits-1 Part B, Motion 74 (any emoji) and how the hold menu holds on
// small and large phones (Done when 9): the six and the new spot pop in,
// the message and its row lift only as far as they must to stay clear of
// the keyboard or the picker, an emoji picked flies to its place and is
// given as it lands. With Reduce Motion on nothing flies.
import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:rounds/core/theme/theme.dart';
import 'package:rounds/core/widgets/widgets.dart';
import 'package:rounds/features/chat/chat_bubble.dart';
import 'package:rounds/features/chat/chat_hold_timing.dart';
import 'package:rounds/features/chat/chat_message.dart';
import 'package:rounds/features/chat/chat_reaction_art.dart';
import 'package:rounds/features/chat/chat_reaction_row.dart';

import '../../support/app_harness.dart'
    show
        Phone,
        everydayPhone,
        largestPhone,
        phoneTextScales,
        smallestPhone,
        strings;
import '../../support/fake_emoji_keyboard.dart';
import '../../support/reachable.dart';
import 'chat_any_emoji_kit.dart';
import 'chat_hold_kit.dart';
import 'chat_hold_motion_test.dart' show popsOf, reduceMotion;
import 'chat_thread_kit.dart';

/// The lifted message in the hold menu.
Finder get _lifted =>
    find.descendant(of: holdMenu, matching: find.text(ownWords));

/// Its bubble, as lifted (drawn at `liftScale`, so a point or so larger
/// than its place).
Finder get _bubble =>
    find.descendant(of: holdMenu, matching: find.byType(ChatBubble));

/// Where the keyboard or the picker's top edge stands on [phone], [tall]
/// points up from the bottom, less the room kept over it.
double _clearOf(Phone phone, double tall) =>
    phone.size.height - tall - ChatReactionAmounts.pickerGap;

void main() {
  test('a row of seven opens one stagger longer than a row of six, and a '
      'row of six exactly as it always did', () {
    expect(
      ChatHoldTiming.six.opening,
      AppDurations.durationFast + AppDurations.durationStagger * 5,
    );
    expect(
      ChatHoldTiming.seven.opening,
      AppDurations.durationFast + AppDurations.durationStagger * 6,
    );
    expect(ChatHoldTiming.six.row.begin, 0);
    expect(ChatHoldTiming.six.reaction(5).end, closeTo(1, 1e-9));
    expect(ChatHoldTiming.seven.reaction(6).end, closeTo(1, 1e-9));
    expect(
      ChatHoldTiming.seven.reaction(6).begin,
      greaterThan(ChatHoldTiming.seven.reaction(5).begin),
    );
    // A spot that comes after a row of six opened pops with the last.
    expect(
      ChatHoldTiming.six.reaction(6).begin,
      ChatHoldTiming.six.reaction(5).begin,
    );
  });

  testWidgets('the six and the new spot pop in, each after the last', (
    tester,
  ) async {
    final hold = emojiWorld(FakeEmojiKeyboard());
    await hold.open(tester);

    await tester.longPress(bubbleOf(friendsWords));
    await tester.pump();
    await tester.pump(AppDurations.durationFast ~/ 2);
    final pops = popsOf(tester);
    // The row's, the six and the seventh spot's.
    expect(pops, hasLength(ChatReaction.values.length + 2));
    expect(pops[1], greaterThan(0));
    expect(pops.last, 0);

    await tester.pumpAndSettle();
    expect(popsOf(tester), everyElement(1));
  });

  testWidgets('iPhone: the message and its row lift with the keyboard, '
      'only as far as they must, and the line about letters sits over it', (
    tester,
  ) async {
    final keyboard = FakeEmojiKeyboard();
    final hold = emojiWorld(keyboard);
    await hold.open(tester);
    await holdOn(tester, ownWords);
    final before = tester.getRect(_lifted);

    await tester.tap(emojiSpot);
    await tester.pumpAndSettle();
    // No keyboard yet: nothing has moved, though the actions are gone.
    expect(tester.getRect(_lifted).top, before.top);

    // Shorter than the room under the message: it stays where it is.
    final room = everydayPhone.size.height - before.bottom;
    raiseKeyboard(tester, room / 2);
    await tester.pumpAndSettle();
    expect(tester.getRect(_lifted).top, before.top);

    // The phone's emoji keyboard, as tall as Caleb's iPhone drew it.
    const tall = 399.0;
    raiseKeyboard(tester, tall);
    await tester.pumpAndSettle();
    final clear = _clearOf(everydayPhone, tall);
    final lifted = tester.getRect(_bubble);
    expect(lifted.bottom, closeTo(clear, 1.5));
    expect(
      tester.getRect(find.byType(ChatReactionRow)).bottom,
      lessThan(lifted.top),
    );
    await expectReachable(tester, emojiSpot, whole: true);

    keyboard.type('a');
    await tester.pumpAndSettle();
    final hint = tester.getRect(find.text(strings.chatEmojiLetterHint));
    expect(hint.bottom, lessThanOrEqualTo(clear + 0.5));
    expect(hint.top, greaterThan(tester.getRect(_lifted).bottom));
    expect(tester.takeException(), isNull);
  });

  testWidgets('a tap on the spot fades its face into the waiting slot, and '
      'the slot fades back when the picking stops (Motion 74, "the slot '
      'opens")', (tester) async {
    final hold = emojiWorld(FakeEmojiKeyboard());
    await hold.open(tester);
    await holdOn(tester, friendsWords);

    Finder part(String name) =>
        find.descendant(of: emojiSpot, matching: find.byKey(ValueKey(name)));
    expect(part('plus'), findsOneWidget);
    expect(part('slot'), findsNothing);

    await tester.tap(emojiSpot);
    await tester.pump();
    await tester.pump(AppDurations.durationFast ~/ 2);
    // Halfway, both are there: one fading out, the other fading in.
    expect(spotIsOpen(tester), isTrue);
    expect(part('plus'), findsOneWidget);
    expect(part('slot'), findsOneWidget);

    await tester.pumpAndSettle();
    expect(part('plus'), findsNothing);
    expect(part('slot'), findsOneWidget);

    // The connection goes with the keyboard open: the picking stops, and
    // the slot fades back into the face the same way.
    hold.world.online.online = false;
    await tester.pump();
    await tester.pump(AppDurations.durationFast ~/ 2);
    expect(spotIsOpen(tester), isFalse);
    expect(part('plus'), findsOneWidget);
    expect(part('slot'), findsOneWidget);
    await tester.pumpAndSettle();
    expect(part('slot'), findsNothing);
    expect(tester.takeException(), isNull);
  });

  testWidgets('Android: Google\'s picker rises as a panel under the '
      'message, which lifts clear of it; a touch on it never closes the '
      'menu', (tester) async {
    final keyboard = FakeEmojiKeyboard.android();
    final hold = emojiWorld(keyboard);
    await hold.open(tester);
    await holdOn(tester, ownWords);
    final panel = find.byKey(FakeEmojiKeyboard.pickerKey);
    expect(panel, findsNothing);

    await tester.tap(emojiSpot);
    await tester.pump();
    await tester.pump(AppDurations.durationBase ~/ 2);
    // On its way up.
    final rising = tester.getRect(panel);
    expect(rising.top, lessThan(everydayPhone.size.height));
    expect(rising.bottom, greaterThan(everydayPhone.size.height));

    await tester.pumpAndSettle();
    final risen = tester.getRect(panel);
    final tall =
        ChatReactionAmounts.pickerHeight + everydayPhone.safeArea.bottom;
    expect(risen.bottom, everydayPhone.size.height);
    expect(risen.height, closeTo(tall, 0.5));
    expect(risen.width, everydayPhone.size.width);
    final lifted = tester.getRect(_bubble);
    expect(lifted.bottom, closeTo(_clearOf(everydayPhone, tall), 1.5));

    await tester.tapAt(risen.center);
    await tester.pumpAndSettle();
    expect(holdMenu, findsOneWidget);

    keyboard.type('🥧');
    await tester.pumpAndSettle();
    expect(holdMenu, findsNothing);
    expect(panel, findsNothing);
    expect(badgeOf(ownWords, pie), findsOneWidget);
  });

  testWidgets('an emoji picked flies from the slot to its place, shrinking, '
      'and is given as it lands', (tester) async {
    final keyboard = FakeEmojiKeyboard();
    final hold = emojiWorld(keyboard);
    await hold.open(tester);
    await holdOn(tester, friendsWords);
    await tester.tap(emojiSpot);
    await tester.pumpAndSettle();
    final slot = tester.getCenter(emojiSpot);

    keyboard.type('🥧');
    await tester.pump();
    await tester.pump();
    final flying = find.byType(ChatEmojiArt);
    expect(flying, findsOneWidget);
    expect(tester.getCenter(flying).dx, closeTo(slot.dx, 1));
    expect(tester.getCenter(flying).dy, closeTo(slot.dy, 1));
    expect(hold.world.chat.reacts, isEmpty, reason: 'not before it lands');

    await tester.pump(AppDurations.durationBase ~/ 2);
    final midway = tester.getRect(flying);
    expect(midway.center.dy, greaterThan(slot.dy));
    expect(midway.width, lessThan(ChatReactionAmounts.holdArt));
    expect(hold.world.chat.reacts, isEmpty);

    await tester.pumpAndSettle();
    expect(hold.world.chat.reacts.single.reaction, pie);
    // Only the badge's is left, within a badge of where the flight went:
    // the bubble's lower edge, at its side.
    expect(flying, findsOneWidget);
    final badge = tester.getRect(badgeOf(friendsWords, pie));
    expect(badge.left - midway.left, lessThan(AppSizes.chipSm));
    expect(
      (badge.center.dy - midway.center.dy).abs(),
      lessThan(AppSizes.chipSm),
    );
  });

  testWidgets('Reduce Motion: nothing flies or pops; the emoji is given at '
      'once and the picker fades in', (tester) async {
    reduceMotion(tester);
    final keyboard = FakeEmojiKeyboard.android();
    final hold = emojiWorld(keyboard);
    await hold.open(tester);
    await holdOn(tester, friendsWords);

    await tester.tap(emojiSpot);
    await tester.pump();
    await tester.pump(MotionPlan.fade.duration ~/ 2);
    // In place at once, fading: it doesn't rise.
    final panel = find.byKey(FakeEmojiKeyboard.pickerKey);
    expect(tester.getRect(panel).bottom, everydayPhone.size.height);
    await tester.pumpAndSettle();

    keyboard.type('🥧');
    await tester.pump();
    expect(hold.world.chat.reacts.single.reaction, pie);
    await tester.pumpAndSettle();
    expect(badgeOf(friendsWords, pie), findsOneWidget);
  });

  for (final phone in [smallestPhone, largestPhone]) {
    for (final scale in phoneTextScales) {
      final where = 'on the ${phone.name} at ${scale}x text';

      testWidgets('Done when 9: the row of seven, the open spot over the '
          'keyboard and the line about letters hold $where', (tester) async {
        final keyboard = FakeEmojiKeyboard();
        final hold = emojiWorld(keyboard);
        await hold.open(tester, phone: phone, textScale: scale);
        // At the largest text the message can be taller than the thread:
        // hold it where it shows.
        final bubble = bubbleOf(ownWords);
        await buildInThread(tester, bubble);
        await tester.ensureVisible(bubble);
        await tester.pumpAndSettle();
        await tester.longPressAt(
          tester.getRect(bubble).intersect(tester.getRect(chatThread)).center,
        );
        await tester.pumpAndSettle();
        expect(tester.takeException(), isNull);
        for (final reaction in ChatReaction.values) {
          await expectReachable(tester, reactionButton(reaction), whole: true);
        }
        await expectReachable(tester, emojiSpot, whole: true);

        await tester.tap(emojiSpot);
        raiseKeyboard(tester, phone.size.height * 0.4);
        await tester.pumpAndSettle();
        keyboard.type('a');
        await tester.pumpAndSettle();
        expect(tester.takeException(), isNull);

        final clear = phone.size.height * 0.6;
        await expectReachable(tester, emojiSpot, whole: true);
        expect(
          tester.getRect(find.byType(ChatReactionRow)).bottom,
          lessThanOrEqualTo(clear),
        );
        expect(find.text(strings.chatEmojiLetterHint), findsOneWidget);

        keyboard.type('🥧');
        await tester.pumpAndSettle();
        expect(tester.takeException(), isNull);
        expect(badgeOf(ownWords, pie), findsOneWidget);
      });
    }
  }
}
