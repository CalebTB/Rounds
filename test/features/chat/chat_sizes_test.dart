// Event chat holds on the smallest and the largest phone, at 1x, 2x and
// 3.1x text (decision 28): a full thread with its days, grey line, New
// line, a reported message, a run, a waiting and a failed message, the
// Muted pill, the countdown and the offline banner; no messages yet; the
// skeleton; the error state; and a cancelled event's chat. No word breaks,
// nothing is cut short, and back, the bell, the box and Send can be
// reached and tapped.
import 'dart:async';

import 'package:flutter/rendering.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:rounds/core/theme/theme.dart';
import 'package:rounds/core/widgets/top_bar/top_bar_back.dart';
import 'package:rounds/core/widgets/top_bar/top_bar_back_arrow.dart';
import 'package:rounds/features/chat/chat_line.dart';
import 'package:rounds/features/chat/chat_outbox.dart';
import 'package:rounds/features/chat/chat_repository.dart';
import 'package:rounds/features/chat/chat_room.dart';
import 'package:rounds/features/chat/chat_screen.dart';
import 'package:rounds/features/chat/chat_send_button.dart';
import 'package:rounds/features/chat/chat_skeleton.dart';
import 'package:rounds/features/events/event_start.dart';

import '../../support/app_harness.dart';
import '../../support/real_font.dart';
import '../../support/reachable.dart';
import 'chat_test_kit.dart';
import 'chat_thread_kit.dart';

/// Everything a thread can show at once, after the event, muted, offline.
String busyChat(ChatWorld world) {
  final id = world.friendsgiving();
  world.chat.addLine(
    id,
    ChatLineEdited(
      actorId: jordan.id,
      actorName: 'Jordan',
      time: true,
      place: true,
      start: StartsAt(central(11, 28, 17)),
      placeName: 'Jordan’s place on the corner of Maple and Elm',
    ),
    sentAt: central(11, 27, 18),
  );
  world.say(
    id,
    jordan,
    'Pushed it an hour so the turkey is done, and the pies have time.',
    central(11, 27, 18, 5),
  );
  world.say(id, jordan, 'Bring chairs.', central(11, 27, 18, 6));
  world.say(id, sam, 'I can. Pick you up at 4:30.', central(11, 28, 10, 58));
  world.chat.readAt[id] = central(11, 28, 11);
  final rude = world.say(id, riley, 'Rude', central(11, 28, 11, 31));
  world.chat.reported.add(rude.id);
  world.chat.addText(
    id,
    authorId: 'left-person',
    body: 'anyone doing green beans?',
    sentAt: central(11, 28, 11, 40),
  );
  world.chat.muted.add(id);
  world.outbox.entries.addAll([
    ChatOutboxEntry(
      clientId: 'waiting',
      room: ChatRoom.event(id),
      authorId: sam.id,
      body: 'Save me a seat.',
      createdAt: central(11, 28, 11, 50),
    ),
    ChatOutboxEntry(
      clientId: 'failed',
      room: ChatRoom.event(id),
      authorId: sam.id,
      body: 'Running late.',
      createdAt: central(11, 28, 11, 55),
      failed: true,
    ),
  ]);
  world.online.online = false;
  world.clock.current = central(11, 30, 12);
  return id;
}

/// [expectReachable] for words in the thread. The thread scrolls in
/// reverse, newest at the bottom, where `Scrollable.ensureVisible`'s
/// alignments swap ends: words taller than the thread are checked here,
/// their top line scrolled to the top and their last to the bottom.
Future<void> expectReadable(WidgetTester tester, Finder words) async {
  await buildInThread(tester, words);
  final thread = find.ancestor(of: words, matching: find.byType(Scrollable));
  final reversed =
      thread.evaluate().isNotEmpty &&
      tester.widget<Scrollable>(thread.first).axisDirection == AxisDirection.up;
  final area = reversed ? tester.getRect(thread.first) : null;
  if (area == null || tester.getSize(words).height <= area.height) {
    await expectReachable(tester, words, tappable: false);
    return;
  }
  await Scrollable.ensureVisible(tester.element(words), alignment: 1);
  await tester.pumpAndSettle();
  final top = tester.getRect(words).top;
  expect(top >= area.top - 0.01 && top < area.bottom, isTrue);
  await Scrollable.ensureVisible(tester.element(words));
  await tester.pumpAndSettle();
  final bottom = tester.getRect(words).bottom;
  expect(bottom <= area.bottom + 0.01 && bottom > area.top, isTrue);
  expect(
    tester.renderObject<RenderParagraph>(words).didExceedMaxLines,
    isFalse,
  );
}

void main() {
  setUpAll(loadRoboto);

  for (final phone in [smallestPhone, largestPhone]) {
    for (final scale in phoneTextScales) {
      final where = 'on the ${phone.name} at ${scale}x text';

      Future<void> expectControls(WidgetTester tester) async {
        for (final control in [
          find.byType(TopBarBack),
          find.byType(TopBarBackArrow),
          find.bySemanticsLabel(strings.chatMute),
          find.bySemanticsLabel(strings.chatUnmute),
          find.byType(ChatSendButton),
          find.byType(EditableText),
        ]) {
          final shown = inChat(control);
          if (shown.evaluate().isEmpty) continue;
          await expectReachable(tester, shown.first, whole: true);
        }
      }

      testWidgets('a busy thread fits $where', (tester) async {
        final world = ChatWorld(sam);
        final id = busyChat(world);
        await world.open(tester, id, phone: phone, textScale: scale);
        expect(tester.takeException(), isNull);

        for (final words in [
          strings.offlineBannerTitle,
          strings.chatOfflineDetail,
          'Chat clears in 5 days',
          strings.chatMuted,
          'Friday',
          'Saturday',
          'Pushed it an hour so the turkey is done, and the pies have time.',
          'Bring chairs.',
          strings.chatNew,
          strings.chatReportedMessage,
          'anyone doing green beans?',
          'Save me a seat.',
          strings.chatWaiting,
          'Running late.',
          strings.chatNotSent,
        ]) {
          await expectReadable(tester, inChat(find.text(words)).first);
        }
        await expectControls(tester);
        expectNoBrokenWords(tester, within: find.byType(ChatScreen));
        expect(tester.takeException(), isNull);
      });

      testWidgets('no messages yet fits $where', (tester) async {
        final world = ChatWorld(sam);
        final id = world.friendsgiving();
        await world.open(tester, id, phone: phone, textScale: scale);
        for (final words in [
          strings.chatEmptyTitle,
          strings.chatEmptyMessage('The Usuals'),
          strings.chatClearsAfter(7),
        ]) {
          await expectReachable(
            tester,
            inChat(find.text(words)),
            tappable: false,
          );
        }
        await expectControls(tester);
        expectNoBrokenWords(tester, within: find.byType(ChatScreen));
        expect(tester.takeException(), isNull);
      });

      testWidgets('the skeleton fits $where', (tester) async {
        final world = ChatWorld(sam);
        final id = busyChat(world);
        final hold = world.chat.hold = Completer<void>();
        await world.pump(tester, phone: phone, textScale: scale);
        await openChat(tester, id, settle: false);
        await tester.pump(LoadingTiming.quietFor);
        await tester.pump(AppDurations.durationSlow);
        expect(inChat(find.byType(ChatSkeleton)), findsOneWidget);
        expect(tester.takeException(), isNull);
        expectNoBrokenWords(tester, within: find.byType(ChatScreen));
        world.chat.hold = null;
        hold.complete();
        await tester.pumpAndSettle();
      });

      testWidgets('the error state fits $where', (tester) async {
        final world = ChatWorld(sam);
        final id = world.friendsgiving();
        world.chat.messagesFailure = const ChatFailure(ChatFailureKind.offline);
        await world.open(tester, id, phone: phone, textScale: scale);
        for (final words in [
          strings.chatLoadFailedTitle,
          strings.eventLoadFailedMessage,
        ]) {
          await expectReachable(
            tester,
            inChat(find.text(words)),
            tappable: false,
          );
        }
        await expectReachable(
          tester,
          inChat(find.text(strings.errorStateTryAgain)),
        );
        expectNoBrokenWords(tester, within: find.byType(ChatScreen));
        expect(tester.takeException(), isNull);
      });

      testWidgets('a cancelled event\'s chat fits $where', (tester) async {
        final world = ChatWorld(sam);
        final id = world.friendsgiving(cancelled: true);
        world.chat.addLine(
          id,
          ChatLineCancelled(actorId: jordan.id, actorName: 'Jordan'),
          sentAt: central(11, 28, 9),
        );
        await world.open(tester, id, phone: phone, textScale: scale);
        await expectReachable(
          tester,
          inChat(find.text('Jordan cancelled the event')),
          tappable: false,
        );
        await expectControls(tester);
        expectNoBrokenWords(tester, within: find.byType(ChatScreen));
        expect(tester.takeException(), isNull);
      });
    }
  }
}
