// A crew chat's pushes (Chat piece 2, Part C; Done when 6): a tap opens
// that group's crew chat, switching to the group first; the banner keeps
// quiet only for the crew chat on screen; and the phone's copy of a crew
// chat clears a year after its newest message, so start-up keeps it.
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:rounds/core/navigation/app_routes.dart';
import 'package:rounds/core/pushes/push_kind.dart';
import 'package:rounds/core/pushes/push_target.dart';
import 'package:rounds/core/setup/setup_gate.dart';
import 'package:rounds/core/theme/theme.dart';
import 'package:rounds/core/widgets/widgets.dart';
import 'package:rounds/features/chat/chat_room.dart';
import 'package:rounds/features/chat/chat_screen.dart';

import '../../support/fake_limits_repository.dart';
import '../../support/fake_pushes.dart';
import '../../support/router_path.dart';
import 'chat_test_kit.dart';
import 'crew_chat_kit.dart';

/// The push lands and the banner's drop runs its course.
Future<void> landed(WidgetTester tester) async {
  await tester.pump();
  await tester.pump();
  await tester.pump(AppDurations.durationBase + AppDurations.durationPress);
}

Finder get banner => find.byType(AppPushBanner);

PushArrival crewPush(String groupId, String groupName) => PushArrival(
  target: PushTarget(kind: PushKind.crewMessage, groupId: groupId),
  title: groupName,
  body: 'Jordan: Saturday works for me.',
);

ProviderContainer containerOf(WidgetTester tester) =>
    ProviderScope.containerOf(tester.element(find.byType(ChatScreen)));

void main() {
  group('the banner over a crew chat', () {
    testWidgets('for the crew chat on screen: no banner; the message just '
        'arrives', (tester) async {
      final world = ChatWorld(sam)..pushes = FakePushMessages();
      world.sayInCrew(alex, 'Who is around Saturday?', noonInCentral);
      await world.openCrewChat(tester);

      world.sayInCrew(jordan, 'Saturday works for me.', noonInCentral);
      world.chat.announce(world.crewChatKey);
      world.pushes!.arrive(crewPush(world.groupId, 'The Usuals'));
      await landed(tester);
      await tester.pumpAndSettle();

      expect(banner, findsNothing);
      expect(find.text('Saturday works for me.'), findsOneWidget);
    });

    testWidgets('for another group\'s crew chat, or an event\'s chat: the '
        'banner shows', (tester) async {
      final world = ChatWorld(sam)..pushes = FakePushMessages();
      final bookClub = world.crew.addGroup(
        name: 'Book Club',
        members: [sam.id, jordan.id],
      );
      final dinner = world.friendsgiving();
      world.sayInCrew(alex, 'Who is around Saturday?', noonInCentral);
      await world.openCrewChat(tester);

      world.pushes!.arrive(crewPush(bookClub, 'Book Club'));
      await landed(tester);
      expect(banner, findsOneWidget);
      expect(find.text('Book Club'), findsOneWidget);
      await tester.pumpAndSettle(const Duration(seconds: 10));

      world.pushes!.arrive(
        PushArrival(
          target: PushTarget(kind: PushKind.chatMessage, eventId: dinner),
          title: 'Friendsgiving',
          body: 'Jordan: Who is bringing pie?',
        ),
      );
      await landed(tester);
      expect(banner, findsOneWidget);
      expect(find.text('Friendsgiving'), findsOneWidget);
    });
  });

  testWidgets('a crew push\'s tap about another group switches to it and '
      'opens its crew chat over Home', (tester) async {
    final world = ChatWorld(sam)..pushes = FakePushMessages();
    final bookClub = world.crew.addGroup(
      name: 'Book Club',
      members: [sam.id, jordan.id],
    );
    world.chat.addText(
      crewKey(bookClub),
      authorId: jordan.id,
      body: 'Next book?',
      sentAt: noonInCentral,
    );
    await world.pump(tester);

    world.pushes!.tap(
      PushTarget(kind: PushKind.crewMessage, groupId: bookClub),
    );
    await tester.pumpAndSettle();

    expect(containerOf(tester).read(currentGroupIdProvider), bookClub);
    expect(routerPath(tester), AppRoutes.crewChatOn(AppRoutes.home, bookClub));
    expect(
      tester.widget<ChatScreen>(find.byType(ChatScreen)).room,
      ChatRoom.group(bookClub),
    );
    expect(find.text('Next book?'), findsOneWidget);
    expect(find.text('Book Club'), findsOneWidget);
  });

  test('a reaction or mention push on a crew message opens the crew chat '
      'too', () {
    for (final kind in ['chat_reaction', 'chat_mention']) {
      final target = PushTarget.fromData({
        PushTarget.kindKey: kind,
        PushTarget.groupIdKey: 'g1',
      });
      expect(target?.kind, PushKind.crewMessage, reason: kind);
      expect(
        target?.location,
        AppRoutes.crewChatOn(AppRoutes.home, 'g1'),
        reason: kind,
      );
    }
  });

  testWidgets('the phone keeps its copy of the crew chat a year past the '
      'newest message, so start-up doesn\'t drop it', (tester) async {
    final world = ChatWorld(sam);
    world.sayInCrew(alex, 'Who is around Saturday?', noonInCentral);
    await world.openCrewChat(tester);

    final copy = world.copies.of(sam.id, world.crewChatKey);
    expect(copy, isNotNull);
    expect(
      copy!.clearsAt,
      noonInCentral.add(const Duration(days: fakeCrewChatKeepDays)),
    );

    await world.copies.dropCleared(
      noonInCentral.add(const Duration(days: fakeCrewChatKeepDays - 1)),
    );
    expect(world.copies.of(sam.id, world.crewChatKey), isNotNull);
  });
}
