// Chat piece 1 · Jump to the original (Motion 41, Done when 8) and the
// "3 new" pill (V2ChatNewBelow, Done when 10).
import 'package:flutter/gestures.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:rounds/core/theme/theme.dart';
import 'package:rounds/features/chat/chat_jump_glow.dart';
import 'package:rounds/features/chat/chat_reply_quote.dart';
import 'package:rounds/features/chat/chat_repository.dart';

import '../../support/app_harness.dart';
import 'chat_hold_motion_test.dart' show reduceMotion;
import 'chat_replies_kit.dart';
import 'chat_test_kit.dart';
import 'chat_thread_kit.dart';

const _original = 'Who has chairs?';
const _reply = 'I do';

/// Friendsgiving with Jordan's question, [between] messages from Riley
/// after it, and Sam's reply to the question at the newest.
({ChatWorld world, String id}) _thread({int between = 40}) {
  final world = ChatWorld(sam);
  final id = world.friendsgiving();
  final asked = world.say(id, jordan, _original, central(11, 27, 9));
  for (var i = 0; i < between; i++) {
    world.say(id, riley, 'Filler $i', central(11, 28, 6 + i ~/ 60, i % 60));
  }
  world.chat.addText(
    id,
    authorId: sam.id,
    body: _reply,
    sentAt: central(11, 28, 11, 59),
    replyToId: asked.id,
  );
  return (world: world, id: id);
}

/// The original's own words, not its quote's.
Finder get _originalWords => inChat(
  find.byElementPredicate(
    (element) =>
        element.widget is Text &&
        (element.widget as Text).data == _original &&
        element.findAncestorWidgetOfExactType<ChatReplyQuote>() == null,
  ),
);

Finder get _shown => _originalWords.hitTestable();

/// The lavender ring round the original's bubble now, or null.
double? _glow(WidgetTester tester) {
  final box = tester.widget<DecoratedBox>(
    find
        .descendant(
          of: find.ancestor(
            of: _originalWords,
            matching: find.byType(ChatJumpGlow),
          ),
          matching: find.byType(DecoratedBox),
        )
        .first,
  );
  final shadows = (box.decoration as BoxDecoration).boxShadow;
  return shadows?.single.spreadRadius;
}

/// Taps the reply's quote. The bubble round it takes a double tap, so a
/// single tap counts once the double tap's wait is over.
Future<void> _tapQuote(WidgetTester tester) async {
  await tester.tap(quoteIn(_reply));
  await tester.pump(kDoubleTapTimeout);
}

void main() {
  group('tapping a quote', () {
    testWidgets('glides to a loaded original, which glows, and Back to newest '
        'takes you down again', (tester) async {
      final (:world, :id) = _thread();
      await world.open(tester, id);
      expect(_shown, findsNothing);

      await _tapQuote(tester);
      await tester.pump();
      await tester.pump();
      // Mid-glide the original isn't there yet.
      await tester.pump(AppDurations.durationBase ~/ 2);
      final halfway = threadPosition(tester).pixels;
      await tester.pump(AppDurations.durationBase);
      expect(threadPosition(tester).pixels, greaterThan(halfway));
      expect(_shown, findsOneWidget);
      // The glow is at its brightest a quarter of the way through.
      await tester.pump(
        AppDurations.durationSlow * 2 * ChatReplyAmounts.glowPeakAt,
      );
      expect(_glow(tester), closeTo(ChatReplyAmounts.glowSpread, 0.5));
      await tester.pumpAndSettle();
      expect(_glow(tester), isNull);
      expect(backPill, findsOneWidget);

      await tester.tap(backPill);
      await tester.pumpAndSettle();
      expect(inChat(find.text(_reply)).hitTestable(), findsOneWidget);
      expect(backPill, findsNothing);
      expect(world.chat.pages, hasLength(1));
    });

    testWidgets('reads back to an original older than what is loaded, then '
        'glides to it', (tester) async {
      final (:world, :id) = _thread(between: chatPageSize);
      await world.open(tester, id);
      expect(world.chat.pages, hasLength(1));
      expect(_originalWords, findsNothing);

      await _tapQuote(tester);
      await tester.pumpAndSettle();

      expect(world.chat.pages, hasLength(2));
      expect(_shown, findsOneWidget);
      expect(backPill, findsOneWidget);
    });

    testWidgets('with Reduce Motion on, jumps without the glide', (
      tester,
    ) async {
      reduceMotion(tester);
      final (:world, :id) = _thread();
      await world.open(tester, id);

      await _tapQuote(tester);
      await tester.pump();
      await tester.pump();
      expect(_shown, findsOneWidget);
      // The glow is there whole, fading in.
      await tester.pump(AppDurations.durationSlow);
      expect(_glow(tester), ChatReplyAmounts.glowSpread);
      await tester.pumpAndSettle();
    });
  });

  group('the "3 new" pill', () {
    Future<ChatWorld> scrolledUp(WidgetTester tester) async {
      final (:world, :id) = _thread();
      await world.open(tester, id);
      final position = threadPosition(tester);
      position.jumpTo(position.maxScrollExtent);
      await tester.pumpAndSettle();
      for (final minute in [0, 1, 2]) {
        world.say(id, jordan, 'New $minute', central(11, 28, 12, minute));
      }
      world.chat.announce(id);
      await tester.pumpAndSettle();
      return world;
    }

    testWidgets('counts what lands while you read further up, and tapping it '
        'goes down to them', (tester) async {
      await scrolledUp(tester);
      expect(inChat(find.text(strings.chatNewBelow(3))), findsOneWidget);

      await tester.tap(inChat(find.text(strings.chatNewBelow(3))));
      await tester.pumpAndSettle();
      expect(inChat(find.text('New 2')).hitTestable(), findsOneWidget);
      expect(inChat(find.text(strings.chatNewBelow(3))), findsNothing);
    });

    testWidgets('clears when you scroll down to the newest yourself', (
      tester,
    ) async {
      await scrolledUp(tester);
      expect(inChat(find.text(strings.chatNewBelow(3))), findsOneWidget);
      final position = threadPosition(tester);
      position.jumpTo(position.minScrollExtent);
      await tester.pumpAndSettle();
      expect(inChat(find.text(strings.chatNewBelow(3))), findsNothing);
      expect(inChat(find.text('New 2')).hitTestable(), findsOneWidget);
    });

    testWidgets('doesn\'t show while you are at the newest', (tester) async {
      final (:world, :id) = _thread();
      await world.open(tester, id);
      world.say(id, jordan, 'New 0', central(11, 28, 12));
      world.chat.announce(id);
      await tester.pumpAndSettle();
      expect(inChat(find.text(strings.chatNewBelow(1))), findsNothing);
      expect(inChat(find.text('New 0')).hitTestable(), findsOneWidget);
    });
  });
}
