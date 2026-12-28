// limits-1, Part C: what the crew chat says about keeping its messages
// (V2CrewChatKept, V2CrewChatKeptEmpty, V2CrewChatLocked,
// V2CrewChatClearing; Motion 75 · The crew chat's lines). Builds 6 and 7,
// Done when 4, 5 and 7, on fakes.
//
// The fake server keeps every message, so a test stands in for the real
// one where it matters: the server never sends a locked message, and
// sends them again once Rounds+ is renewed.
import 'dart:async';

import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';
import 'package:rounds/core/auth/stand_in/test_people.dart';
import 'package:rounds/core/navigation/app_routes.dart';
import 'package:rounds/core/theme/theme.dart';
import 'package:rounds/features/chat/chat_line.dart';
import 'package:rounds/features/chat/chat_locked_line.dart';
import 'package:rounds/features/chat/chat_notice_row.dart';
import 'package:rounds/features/chat/chat_screen.dart';
import 'package:rounds/features/chat/chat_thread_view.dart';
import 'package:rounds/features/chat/crew_chat_empty.dart';
import 'package:rounds/features/home/home_screen.dart';
import 'package:rounds/features/plus/buy/buy_screen.dart';

import '../../support/app_harness.dart';
import '../../support/fake_group_limits_repository.dart';
import '../../support/memory_group_plus.dart';
import 'chat_test_kit.dart';
import 'crew_chat_kit.dart';

final casey = testPeople[4];
final morgan = testPeople[5];
final taylor = testPeople[6];

/// A year before the test's noon: what was sent at or before it is locked.
final lock = noonInCentral.subtract(const Duration(days: 365));

/// Thursday, Jan 14, 2027 at 3 AM Central: when the locked messages go.
final goes = DateTime.utc(2027, 1, 14, 9);

const lockedWords =
    'Older messages are locked until Rounds+ is renewed. They’re deleted on '
    'Thu, Jan 14.';
const clearingWords =
    'Without Rounds+, messages over a year old are deleted on Thu, Jan 14.';
const clearsWords = 'Messages clear after a year';
const keptWords = 'Messages are kept';

/// The Usuals after their Rounds+ ended, three messages inside the year.
ChatWorld lapsedWorld() {
  final world = ChatWorld(sam);
  world.groupLimits.byGroup[world.groupId] = fakeLapsedGroupLimits(
    lockedBefore: lock,
    clearsAt: goes,
  );
  world
    ..sayInCrew(jordan, 'Leftovers at mine tonight.', central(11, 28, 8, 2))
    ..sayInCrew(taylor, 'Is there pie left?', central(11, 28, 8, 15))
    ..sayInCrew(morgan, 'On my way.', central(11, 28, 8, 21));
  return world;
}

/// Whether the notice at the top says the messages are kept.
bool noticeKept(WidgetTester tester) =>
    tester.widget<ChatNoticeRow>(inChat(find.byType(ChatNoticeRow))).kept;

void main() {
  group('a group that never had Rounds+', () {
    testWidgets('says "Messages clear after a year", as today, and nothing '
        'about Rounds+', (tester) async {
      final world = ChatWorld(sam);
      world
        ..sayInCrew(
          alex,
          'From last autumn.',
          lock.subtract(const Duration(days: 3)),
        )
        ..sayInCrew(jordan, 'Saturday works for me.', central(11, 28, 10, 41));
      await world.openCrewChat(tester);

      expect(inChat(find.text(clearsWords)), findsOneWidget);
      expect(noticeKept(tester), isFalse);
      expect(inChat(find.text(keptWords)), findsNothing);
      expect(find.byType(ChatLockedLine), findsNothing);
      expect(find.textContaining('Rounds+'), findsNothing);
      expect(find.bySemanticsLabel(RegExp('Rounds\\+')), findsNothing);
      // Nothing is locked for it, however old.
      expect(inChat(find.text('From last autumn.')), findsOneWidget);
    });

    testWidgets('its empty chat reads as today', (tester) async {
      reduceMotion(tester);
      final world = ChatWorld(sam);
      await world.openCrewChat(tester);

      expect(inChat(find.text(strings.crewChatEmptyMessage)), findsOneWidget);
      expect(find.textContaining('Messages are kept'), findsNothing);
      expect(find.textContaining('Rounds+'), findsNothing);
    });
  });

  group('with Rounds+ (V2CrewChatKept, V2CrewChatKeptEmpty)', () {
    testWidgets('the small line at the top says "Messages are kept"', (
      tester,
    ) async {
      final world = ChatWorld(sam);
      world.groupLimits.byGroup[world.groupId] = fakePlusGroupLimits;
      world
        ..sayInCrew(
          alex,
          'From two summers ago.',
          lock.subtract(const Duration(days: 300)),
        )
        ..sayInCrew(jordan, 'I’ll bring the pie.', central(11, 28, 12, 41));
      await world.openCrewChat(tester);

      expect(inChat(find.text(keptWords)), findsOneWidget);
      expect(noticeKept(tester), isTrue);
      expect(inChat(find.text(clearsWords)), findsNothing);
      expect(find.byType(ChatLockedLine), findsNothing);
      // Every message, however old.
      await tester.scrollUntilVisible(
        find.text('From two summers ago.'),
        -200,
        scrollable: find
            .descendant(
              of: find.byType(ChatScreen),
              matching: find.byType(Scrollable),
            )
            .first,
      );
      expect(inChat(find.text('From two summers ago.')), findsOneWidget);
    });

    testWidgets('before its limits can be read it goes by what the phone '
        'remembers: a kept chat never says it clears', (tester) async {
      final world = ChatWorld(sam);
      world.groupLimits.error = Exception('offline');
      world.groupPlus.kept[MemoryGroupPlus.keyFor(sam.id, world.groupId)] =
          true;
      world.sayInCrew(jordan, 'I’ll bring the pie.', central(11, 28, 12, 41));
      await world.openCrewChat(tester);

      expect(inChat(find.text(keptWords)), findsOneWidget);
      expect(noticeKept(tester), isTrue);
      expect(inChat(find.text(clearsWords)), findsNothing);
    });

    testWidgets('a phone that remembers nothing shows a free group\'s line '
        'until the limits are read', (tester) async {
      final world = ChatWorld(sam);
      world.groupLimits.byGroup[world.groupId] = fakePlusGroupLimits;
      final read = world.groupLimits.hold = Completer<void>();
      world.sayInCrew(jordan, 'I’ll bring the pie.', central(11, 28, 12, 41));
      await world.openCrewChat(tester);
      expect(noticeKept(tester), isFalse);

      world.groupLimits.hold = null;
      read.complete();
      await tester.pumpAndSettle();
      expect(noticeKept(tester), isTrue);
    });

    testWidgets('the empty chat says so too', (tester) async {
      reduceMotion(tester);
      final world = ChatWorld(sam);
      world.groupLimits.byGroup[world.groupId] = fakePlusGroupLimits;
      await world.openCrewChat(tester);

      expect(inChat(find.byType(CrewChatEmpty)), findsOneWidget);
      expect(
        inChat(
          find.text(
            'Everyone in the group can read this chat. Messages are kept.',
          ),
        ),
        findsOneWidget,
      );
      expect(inChat(find.text(strings.crewChatEmptyMessage)), findsNothing);
      expect(inChat(find.text(keptWords)), findsOneWidget);
    });

    testWidgets('the line changes when Rounds+ starts and when it ends, '
        'with the chat open', (tester) async {
      final world = ChatWorld(sam);
      world.sayInCrew(jordan, 'Saturday works.', central(11, 28, 10, 41));
      await world.openCrewChat(tester);
      expect(inChat(find.text(clearsWords)), findsOneWidget);

      world.groupLimits.change(world.groupId, fakePlusGroupLimits);
      await tester.pumpAndSettle();
      expect(inChat(find.text(keptWords)), findsOneWidget);
      expect(inChat(find.text(clearsWords)), findsNothing);

      world.groupLimits.change(world.groupId, fakeFreeGroupLimits);
      await tester.pumpAndSettle();
      expect(inChat(find.text(clearsWords)), findsOneWidget);
      expect(inChat(find.text(keptWords)), findsNothing);
      expect(find.byType(ChatScreen), findsOneWidget);
    });
  });

  group('when Rounds+ has ended (V2CrewChatLocked)', () {
    testWidgets('a plain grey line sits where the locked messages start, '
        'with the day they are deleted, above the oldest message there is '
        'to read', (tester) async {
      final world = lapsedWorld();
      await world.openCrewChat(tester);

      expect(inChat(find.text(lockedWords)), findsOneWidget);
      expect(inChat(find.text(clearsWords)), findsOneWidget);
      expect(noticeKept(tester), isFalse);
      final line = tester.getRect(find.byType(ChatLockedLine));
      final oldest = tester.getRect(
        inChat(find.text('Leftovers at mine tonight.')),
      );
      expect(line.bottom, lessThanOrEqualTo(oldest.top));
      // Grey, small, centred.
      final words = tester.widget<Text>(inChat(find.text(lockedWords)));
      expect(words.style!.fontSize, AppTextStyles.footnote.fontSize);
      expect(words.textAlign, TextAlign.center);
      expect(line.height, greaterThanOrEqualTo(AppSizes.tapMin));
      expect(
        find.bySemanticsLabel(lockedWords),
        findsOneWidget,
        reason: 'a screen reader hears it as one button',
      );
    });

    testWidgets('offline, opened again from the phone\'s copy, the line is '
        'still over its oldest message', (tester) async {
      final world = lapsedWorld()..serverFollowsConnection();
      await world.openCrewChat(tester);
      expect(inChat(find.byType(ChatLockedLine)), findsOneWidget);
      GoRouter.of(tester.element(find.byType(ChatLockedLine))).pop();
      await tester.pumpAndSettle();
      expect(find.byType(ChatLockedLine), findsNothing);

      world.online.online = false;
      final router = GoRouter.of(tester.element(find.byType(HomeScreen)));
      unawaited(
        router.push(AppRoutes.crewChatOn(AppRoutes.home, world.groupId)),
      );
      await tester.pumpAndSettle();

      expect(inChat(find.text('On my way.')), findsOneWidget);
      expect(inChat(find.text(lockedWords)), findsOneWidget);
      expect(
        tester.getRect(find.byType(ChatLockedLine)).bottom,
        lessThanOrEqualTo(
          tester.getRect(inChat(find.text('Leftovers at mine tonight.'))).top,
        ),
      );
    });

    testWidgets('offline, the oldest of a copy of a longer chat is not '
        'taken for the oldest there is: no line over it', (tester) async {
      final world = lapsedWorld()..serverFollowsConnection();
      for (var i = 0; i < 150; i++) {
        world.sayInCrew(
          i.isEven ? alex : casey,
          'Autumn $i',
          central(10, 1, 9).add(Duration(minutes: i)),
        );
      }
      await world.openCrewChat(tester);
      GoRouter.of(tester.element(find.byType(ChatThreadView))).pop();
      await tester.pumpAndSettle();

      world.online.online = false;
      final router = GoRouter.of(tester.element(find.byType(HomeScreen)));
      unawaited(
        router.push(AppRoutes.crewChatOn(AppRoutes.home, world.groupId)),
      );
      await tester.pumpAndSettle();
      expect(inChat(find.text('On my way.')), findsOneWidget);
      // Up to the first message the copy holds, the chat's 54th.
      for (var i = 0; i < 100; i++) {
        if (inChat(find.text('Autumn 53')).evaluate().isNotEmpty) break;
        await tester.drag(find.byType(ChatThreadView), const Offset(0, 500));
        await tester.pumpAndSettle();
      }
      expect(inChat(find.text('Autumn 53')), findsOneWidget);
      expect(find.byType(ChatLockedLine), findsNothing);
    });

    testWidgets('a locked message the phone still holds is left out', (
      tester,
    ) async {
      final world = lapsedWorld();
      world
        ..sayInCrew(alex, 'Two summers ago.', lock, id: 'locked')
        ..sayInCrew(
          casey,
          'Just inside the year.',
          lock.add(const Duration(minutes: 1)),
          id: 'open',
        );
      await world.openCrewChat(tester);
      await tester.dragUntilVisible(
        find.byType(ChatLockedLine),
        find.byType(ChatThreadView),
        const Offset(0, 200),
      );
      await tester.pumpAndSettle();

      expect(inChat(find.text('Two summers ago.')), findsNothing);
      expect(inChat(find.text('Just inside the year.')), findsOneWidget);
      expect(
        tester.getRect(find.byType(ChatLockedLine)).bottom,
        lessThanOrEqualTo(
          tester.getRect(inChat(find.text('Just inside the year.'))).top,
        ),
      );
    });

    testWidgets('with every message locked the line stands over the empty '
        'chat', (tester) async {
      reduceMotion(tester);
      final world = ChatWorld(sam);
      world.groupLimits.byGroup[world.groupId] = fakeLapsedGroupLimits(
        lockedBefore: lock,
        clearsAt: goes,
      );
      await world.openCrewChat(tester);

      expect(inChat(find.text(lockedWords)), findsOneWidget);
      expect(inChat(find.byType(CrewChatEmpty)), findsOneWidget);
      expect(
        tester.getRect(find.byType(ChatLockedLine)).bottom,
        lessThanOrEqualTo(
          tester.getRect(inChat(find.byType(CrewChatEmpty))).top + 0.01,
        ),
      );
    });

    testWidgets('the day is the phone\'s own: late on the 13th in Central '
        'reads Wed, Jan 13', (tester) async {
      final world = lapsedWorld();
      world.groupLimits.byGroup[world.groupId] = fakeLapsedGroupLimits(
        lockedBefore: lock,
        // 11 PM Central on Wednesday the 13th.
        clearsAt: DateTime.utc(2027, 1, 14, 5),
      );
      await world.openCrewChat(tester);
      expect(
        inChat(
          find.text(
            'Older messages are locked until Rounds+ is renewed. They’re '
            'deleted on Wed, Jan 13.',
          ),
        ),
        findsOneWidget,
      );
    });

    testWidgets('a tap opens the group\'s Buy screen', (tester) async {
      final world = lapsedWorld();
      await world.openCrewChat(tester);

      await tester.tap(find.byType(ChatLockedLine));
      await tester.pumpAndSettle();
      expect(
        tester.widget<BuyScreen>(find.byType(BuyScreen)).groupId,
        world.groupId,
      );
    });

    testWidgets('no other chat shows it: not the group\'s event chats', (
      tester,
    ) async {
      final world = lapsedWorld();
      final id = world.friendsgiving();
      world.say(id, jordan, 'Door’s open.', central(11, 28, 11));
      await world.open(tester, id);

      expect(find.byType(ChatLockedLine), findsNothing);
      expect(find.textContaining('Rounds+'), findsNothing);
    });

    testWidgets('once Rounds+ is renewed the line folds away, the older '
        'messages come back and the top says they are kept', (tester) async {
      final world = lapsedWorld();
      await world.openCrewChat(tester);
      expect(inChat(find.text(lockedWords)), findsOneWidget);
      final reads = world.chat.pages.length;

      // The server sends the locked messages again from here on.
      world
        ..sayInCrew(
          alex,
          'Two summers ago.',
          lock.subtract(const Duration(days: 200)),
          id: 'older-1',
        )
        ..sayInCrew(
          casey,
          'The summer after.',
          lock.subtract(const Duration(days: 20)),
          id: 'older-2',
        );
      world.groupLimits.change(world.groupId, fakePlusGroupLimits);
      await tester.pump();
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 16));
      await tester.pump(AppDurations.durationFast ~/ 2);
      // The older page is asked for though the chat had been read to its
      // start: it starts further back now.
      expect(world.chat.pages.length, greaterThan(reads));
      expect(world.chat.pages.last.before, isNotNull);

      await tester.pumpAndSettle();
      expect(find.byType(ChatLockedLine), findsNothing);
      expect(inChat(find.text(lockedWords)), findsNothing);
      expect(inChat(find.text(keptWords)), findsOneWidget);
      expect(inChat(find.text('Two summers ago.')), findsOneWidget);
      expect(inChat(find.text('The summer after.')), findsOneWidget);
      expect(
        tester.getRect(inChat(find.text('The summer after.'))).bottom,
        lessThanOrEqualTo(
          tester.getRect(inChat(find.text('Leftovers at mine tonight.'))).top,
        ),
      );
    });

    // The crew chat itself runs over on the smallest phone at this size,
    // with or without these lines (the part note's known bugs).
    for (final phone in [everydayPhone, largestPhone]) {
      testWidgets('the line holds on the ${phone.name} at the largest '
          'text', (tester) async {
        final world = lapsedWorld();
        await world.openCrewChat(
          tester,
          phone: phone,
          textScale: largestTextScale,
        );
        expect(tester.takeException(), isNull);
        await tester.dragUntilVisible(
          find.byType(ChatLockedLine),
          find.byType(ChatThreadView),
          const Offset(0, 100),
          maxIteration: 80,
        );
        await tester.pumpAndSettle();
        final line = tester.getRect(find.byType(ChatLockedLine));
        expect(line.left, greaterThanOrEqualTo(0));
        expect(line.right, lessThanOrEqualTo(phone.size.width));
        expect(tester.takeException(), isNull);
      });
    }
  });

  group('14 days before they go (V2CrewChatClearing)', () {
    testWidgets('the warning is a grey line in the thread, with the day', (
      tester,
    ) async {
      final world = lapsedWorld();
      world.chat.addLine(
        world.crewChatKey,
        ChatLineClearing(clearsAt: goes),
        sentAt: central(11, 28, 9),
      );
      world.sayInCrew(alex, 'Do we need ice?', central(11, 28, 10, 3));
      await world.openCrewChat(tester);

      expect(inChat(find.text(clearingWords)), findsOneWidget);
      final warning = tester.getRect(inChat(find.text(clearingWords)));
      expect(
        warning.top,
        greaterThanOrEqualTo(
          tester.getRect(inChat(find.text('On my way.'))).bottom,
        ),
      );
      expect(
        warning.bottom,
        lessThanOrEqualTo(
          tester.getRect(inChat(find.text('Do we need ice?'))).top,
        ),
      );
      // It isn't a button: only the locked line opens anything.
      await tester.tap(inChat(find.text(clearingWords)));
      await tester.pumpAndSettle();
      expect(find.byType(ChatScreen), findsOneWidget);
    });

    testWidgets('it stays in the thread after Rounds+ is renewed', (
      tester,
    ) async {
      final world = lapsedWorld();
      world.chat.addLine(
        world.crewChatKey,
        ChatLineClearing(clearsAt: goes),
        sentAt: central(11, 28, 9),
      );
      await world.openCrewChat(tester);
      expect(inChat(find.text(clearingWords)), findsOneWidget);

      world.groupLimits.change(world.groupId, fakePlusGroupLimits);
      await tester.pumpAndSettle();
      expect(inChat(find.text(clearingWords)), findsOneWidget);
      expect(find.byType(ChatLockedLine), findsNothing);
    });

    // The crew chat itself runs over on the smallest phone at this size,
    // with or without these lines (the part note's known bugs).
    for (final phone in [everydayPhone, largestPhone]) {
      testWidgets('it holds on the ${phone.name} at the largest text', (
        tester,
      ) async {
        final world = lapsedWorld();
        world.chat.addLine(
          world.crewChatKey,
          ChatLineClearing(clearsAt: goes),
          sentAt: central(11, 28, 9),
        );
        await world.openCrewChat(
          tester,
          phone: phone,
          textScale: largestTextScale,
        );
        expect(tester.takeException(), isNull);
        final words = find.text(clearingWords, skipOffstage: false);
        expect(words, findsOneWidget);
      });
    }
  });
}
