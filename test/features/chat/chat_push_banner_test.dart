// The in-app push banner (Motion 9) while a chat is open. The chat sits on
// the root navigator over the tabs (`AppTab.coveringRoutes`), and the
// banner's host sits above every route, in the app's builder: phone
// findings 1 and 2 of Sprint 9's run on a real iPhone (Dec 2).
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:rounds/core/pushes/push_kind.dart';
import 'package:rounds/core/pushes/push_target.dart';
import 'package:rounds/core/theme/theme.dart';
import 'package:rounds/core/widgets/widgets.dart';
import 'package:rounds/features/chat/chat_screen.dart';

import '../../support/app_harness.dart';
import '../../support/fake_pushes.dart';
import 'chat_test_kit.dart';

/// Sam's phone, pushes on, open on Friendsgiving's chat, with Game night
/// in the group too.
Future<({ChatWorld world, String id, String other})> openWithPushes(
  WidgetTester tester,
) async {
  final world = ChatWorld(sam)..pushes = FakePushMessages();
  final id = world.friendsgiving();
  final other = world.friendsgiving(id: 'game-night', title: 'Game night');
  await world.open(tester, id);
  return (world: world, id: id, other: other);
}

/// The push lands and the banner's drop runs its course.
Future<void> landed(WidgetTester tester) async {
  await tester.pump();
  await tester.pump();
  await tester.pump(AppDurations.durationBase + AppDurations.durationPress);
}

Finder get banner => find.byType(AppPushBanner);

/// The style [text] in the banner is painted with: its own merged over the
/// default text style above it.
TextStyle paintedStyle(WidgetTester tester, String text) => tester
    .widget<RichText>(
      find.descendant(
        of: banner,
        matching: find.byWidgetPredicate(
          (widget) => widget is RichText && widget.text.toPlainText() == text,
        ),
      ),
    )
    .text
    .style!;

void main() {
  testWidgets('over the chat, the banner has its text style and its '
      'Material: no yellow debug underline', (tester) async {
    final app = await openWithPushes(tester);

    app.world.pushes!.arrive(
      PushArrival(
        target: PushTarget(kind: PushKind.reminder, eventId: app.other),
        title: 'Game night is tomorrow',
        body: 'Sun at 7 PM',
      ),
    );
    await landed(tester);

    expect(banner, findsOneWidget);
    for (final words in ['Game night is tomorrow', 'Sun at 7 PM']) {
      final style = paintedStyle(tester, words);
      expect(style.decoration, isNot(TextDecoration.underline), reason: words);
      expect(style.decorationStyle, isNot(TextDecorationStyle.double));
      expect(style.fontFamily, isNot('monospace'), reason: words);
    }
    expect(
      find.ancestor(
        of: find.text('Sun at 7 PM'),
        matching: find.byType(Material),
      ),
      findsWidgets,
    );
  });

  testWidgets('over the tabs too: the host is above every route, so the '
      'underline was never only the chat\'s', (tester) async {
    final world = ChatWorld(sam)..pushes = FakePushMessages();
    final id = world.friendsgiving();
    await world.pump(tester);

    world.pushes!.arrive(
      PushArrival(
        target: PushTarget(kind: PushKind.reminder, eventId: id),
        title: 'Friendsgiving is tomorrow',
      ),
    );
    await landed(tester);

    final style = paintedStyle(tester, 'Friendsgiving is tomorrow');
    expect(style.decoration, isNot(TextDecoration.underline));
  });

  group('a chat push while a chat shows', () {
    PushArrival chatPush(String eventId, String title) => PushArrival(
      target: PushTarget(kind: PushKind.chatMessage, eventId: eventId),
      title: title,
      body: 'Jordan: Who is bringing pie?',
    );

    testWidgets('for the chat on screen: no banner; the message just '
        'arrives in the thread', (tester) async {
      final app = await openWithPushes(tester);

      app.world.say(app.id, jordan, 'Who is bringing pie?', noonInCentral);
      app.world.chat.announce(app.id);
      app.world.pushes!.arrive(chatPush(app.id, 'Friendsgiving'));
      await landed(tester);

      expect(banner, findsNothing);
      expect(inChat(find.text('Who is bringing pie?')), findsOneWidget);
    });

    testWidgets("for another event's chat: the banner shows", (tester) async {
      final app = await openWithPushes(tester);

      app.world.pushes!.arrive(chatPush(app.other, 'Game night'));
      await landed(tester);

      expect(banner, findsOneWidget);
      expect(find.text('Game night'), findsOneWidget);
    });

    testWidgets('any other kind about the same event: the banner shows', (
      tester,
    ) async {
      final app = await openWithPushes(tester);

      app.world.pushes!.arrive(
        PushArrival(
          target: PushTarget(kind: PushKind.reminder, eventId: app.id),
          title: 'Friendsgiving is tomorrow',
        ),
      );
      await landed(tester);

      expect(banner, findsOneWidget);
    });

    testWidgets('once the chat has closed, its pushes show the banner again', (
      tester,
    ) async {
      final app = await openWithPushes(tester);
      await tester.tap(
        inChat(find.bySemanticsLabel(strings.topBarBack('Friendsgiving'))),
      );
      await tester.pumpAndSettle();
      expect(find.byType(ChatScreen), findsNothing);

      app.world.pushes!.arrive(chatPush(app.id, 'Friendsgiving'));
      await landed(tester);

      expect(banner, findsOneWidget);
    });
  });
}
