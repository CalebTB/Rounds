// The crew chat on fakes (Chat piece 2, Part C): a group's chat in the
// same fake server as the event chats, kept by its room's key, and opened
// over Home as a crew push or bell row opens it.
import 'dart:async';

import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';
import 'package:rounds/core/auth/stand_in/test_people.dart';
import 'package:rounds/core/navigation/app_routes.dart';
import 'package:rounds/features/chat/chat_message.dart';
import 'package:rounds/features/home/home_screen.dart';

import '../../support/app_harness.dart';
import 'chat_test_kit.dart';

/// The fake server's key for [groupId]'s crew chat.
String crewKey(String groupId) => ChatRoom.group(groupId).storageKey;

/// The crew chat of a [ChatWorld]'s group, The Usuals.
extension CrewChatWorld on ChatWorld {
  /// The Usuals' crew chat's room.
  ChatRoom get crewRoom => ChatRoom.group(groupId);

  /// Its key in the fake server.
  String get crewChatKey => crewKey(groupId);

  /// [author]'s message in the crew chat at [at].
  ChatMessage sayInCrew(
    TestPerson author,
    String body,
    DateTime at, {
    String? id,
  }) => chat.addText(
    crewChatKey,
    authorId: author.id,
    body: body,
    sentAt: at,
    id: id,
  );

  /// Opens the app on Home, then the crew chat over it. With [settle]
  /// false it lets the first frames run, as an empty crew chat's faces
  /// drift on and never settle.
  Future<void> openCrewChat(
    WidgetTester tester, {
    Phone phone = everydayPhone,
    double textScale = 1,
    bool settle = true,
  }) async {
    await pump(tester, phone: phone, textScale: textScale);
    final router = GoRouter.of(tester.element(find.byType(HomeScreen)));
    unawaited(router.push(AppRoutes.crewChatOn(AppRoutes.home, groupId)));
    if (settle) {
      await tester.pumpAndSettle();
    } else {
      await settleFor(tester);
    }
  }
}

/// Lets an empty crew chat land, frame by frame, for as long as a screen
/// takes to open and read: its faces drift on, so it never settles.
Future<void> settleFor(WidgetTester tester, {int frames = 40}) async {
  for (var i = 0; i < frames; i++) {
    await tester.pump(const Duration(milliseconds: 50));
  }
}

/// With Reduce Motion on, an empty crew chat's faces keep still, so it
/// settles.
void reduceMotion(WidgetTester tester) {
  tester.platformDispatcher.accessibilityFeaturesTestValue =
      const FakeAccessibilityFeatures(disableAnimations: true);
  addTearDown(tester.platformDispatcher.clearAccessibilityFeaturesTestValue);
}
