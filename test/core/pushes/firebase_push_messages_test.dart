// What a Firebase message means to the app, and Firebase staying off until
// its build-time settings are there (Sprint 6, decision 6).
import 'package:firebase_messaging/firebase_messaging.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:rounds/core/config/app_config.dart';
import 'package:rounds/core/pushes/firebase_push_messages.dart';
import 'package:rounds/core/pushes/push_kind.dart';
import 'package:rounds/core/pushes/push_target.dart';

void main() {
  group('a push that arrives while the app is open', () {
    test('carries its target and its bell row from the data, and its words '
        'from the notification', () {
      final arrival = pushArrivalOf(
        const RemoteMessage(
          data: {
            PushTarget.kindKey: 'reminder',
            PushTarget.eventIdKey: 'e1',
            PushTarget.notificationIdKey: 'n1',
          },
          notification: RemoteNotification(
            title: 'Friendsgiving is tomorrow',
            body: 'Sat at 5 PM',
          ),
        ),
      );
      expect(
        arrival,
        const PushArrival(
          target: PushTarget(kind: PushKind.reminder, eventId: 'e1'),
          notificationId: 'n1',
          title: 'Friendsgiving is tomorrow',
          body: 'Sat at 5 PM',
        ),
      );
    });

    test('with no notification part it still opens, with no words', () {
      final arrival = pushArrivalOf(
        const RemoteMessage(
          data: {
            PushTarget.kindKey: 'santa_drawn',
            PushTarget.eventIdKey: 'e1',
          },
        ),
      );
      expect(arrival?.target.kind, PushKind.santaDrawn);
      expect(arrival?.title, isNull);
    });

    test("a kind this build doesn't know, or no event, is let go", () {
      expect(
        pushArrivalOf(
          const RemoteMessage(
            data: {
              PushTarget.kindKey: 'expense_added',
              PushTarget.eventIdKey: 'e1',
            },
          ),
        ),
        isNull,
      );
      expect(
        pushArrivalOf(
          const RemoteMessage(data: {PushTarget.kindKey: 'reminder'}),
        ),
        isNull,
      );
    });
  });

  test('with no Firebase settings at build time there are no options, so '
      'Firebase never starts and the app runs on NoPushMessages', () {
    expect(AppConfig.firebaseOptions(TargetPlatform.iOS), isNull);
    expect(AppConfig.firebaseOptions(TargetPlatform.android), isNull);
  });
}
