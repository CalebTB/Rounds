// Crew chat pushes (Chat piece 2, Builds 7 and 8): a crew_message push, and
// a reaction or a mention on a crew message, open that group's crew chat
// over Home; a reaction or mention in an event's chat opens its chat. While
// a crew chat is on screen, a push about it shows no banner.
import 'package:flutter_test/flutter_test.dart';
import 'package:rounds/core/navigation/app_routes.dart';
import 'package:rounds/core/pushes/chat_on_screen.dart';
import 'package:rounds/core/pushes/push_kind.dart';
import 'package:rounds/core/pushes/push_target.dart';

void main() {
  test('crew_message is about the group, needs nobody, and is no event\'s', () {
    expect(PushKind.fromServer('crew_message'), PushKind.crewMessage);
    expect(PushKind.crewMessage.aboutEvent, isFalse);
    expect(PushKind.crewMessage.needsYou, isFalse);
  });

  group('a push\'s data', () {
    test('a crew message opens its group\'s crew chat over Home', () {
      final target = PushTarget.fromData({
        PushTarget.kindKey: 'crew_message',
        PushTarget.notificationIdKey: 'n1',
        PushTarget.groupIdKey: 'g1',
      });
      expect(
        target,
        const PushTarget(kind: PushKind.crewMessage, groupId: 'g1'),
      );
      expect(target!.location, AppRoutes.crewChatOn(AppRoutes.home, 'g1'));
      expect(target.location, '/home/crew-chat/g1');
      expect(target.opensTab, isFalse);
    });

    test('a crew message with no group is left out', () {
      expect(PushTarget.fromData({PushTarget.kindKey: 'crew_message'}), isNull);
    });

    test('a reaction or a mention on a crew message, with its group and no '
        'event, opens the crew chat', () {
      for (final kind in ['chat_reaction', 'chat_mention']) {
        final target = PushTarget.fromData({
          PushTarget.kindKey: kind,
          PushTarget.groupIdKey: 'g1',
          'message_id': 'm1',
        });
        expect(
          target,
          const PushTarget(kind: PushKind.crewMessage, groupId: 'g1'),
          reason: kind,
        );
      }
    });

    test('a reaction or a mention in an event\'s chat opens that chat', () {
      for (final kind in ['chat_reaction', 'chat_mention']) {
        final target = PushTarget.fromData({
          PushTarget.kindKey: kind,
          PushTarget.eventIdKey: 'e1',
          PushTarget.groupIdKey: 'g1',
        });
        expect(target?.kind, PushKind.chatMessage, reason: kind);
        expect(target?.location, AppRoutes.chatOn(AppRoutes.home, 'e1'));
        expect(target?.groupId, 'g1');
      }
    });

    test('a reaction or a mention naming neither is left out', () {
      expect(
        PushTarget.fromData({PushTarget.kindKey: 'chat_reaction'}),
        isNull,
      );
    });

    test('a kind this build doesn\'t know is still left out', () {
      expect(
        PushTarget.fromData({
          PushTarget.kindKey: 'headcount_answer',
          PushTarget.groupIdKey: 'g1',
        }),
        isNull,
      );
    });
  });

  group('the chat on screen', () {
    const crew = PushTarget(kind: PushKind.crewMessage, groupId: 'g1');
    const event = PushTarget(kind: PushKind.chatMessage, eventId: 'e1');

    test('a crew chat on screen leaves out its own pushes only', () {
      final screen = ChatOnScreen()..showsCrew('g1');
      expect(screen.shown(crew), isTrue);
      expect(
        screen.shown(
          const PushTarget(kind: PushKind.crewMessage, groupId: 'g2'),
        ),
        isFalse,
      );
      expect(screen.shown(event), isFalse);
    });

    test('the latest chat on screen wins, and leaving another keeps it', () {
      final screen = ChatOnScreen()
        ..shows('e1')
        ..showsCrew('g1')
        ..leaves('e1');
      expect(screen.shown(crew), isTrue);
      expect(screen.shown(event), isFalse);
      screen.leavesCrew('g1');
      expect(screen.shown(crew), isFalse);
      screen
        ..showsCrew('g1')
        ..shows('e1');
      expect(screen.shown(crew), isFalse);
      expect(screen.shown(event), isTrue);
    });
  });
}
