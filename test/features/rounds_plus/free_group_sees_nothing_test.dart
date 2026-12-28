// hidden-1, Builds 6: a group without Rounds+ never sees a word about it,
// nor a padlock, anywhere it plans (Caleb, Dec 27, 2026). Each screen is
// opened on a phone tall enough to build all of it, and every word on it,
// drawn or read out, is looked through.
//
// Group settings alone has the one plain word, on the row that opens the
// Buy screen (plus-1).
import 'dart:async';

import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';
import 'package:rounds/core/auth/stand_in/test_people.dart';
import 'package:rounds/core/clock/calendar_day.dart';
import 'package:rounds/core/navigation/app_routes.dart';
import 'package:rounds/core/widgets/widgets.dart';
import 'package:rounds/features/chat/chat_screen.dart';
import 'package:rounds/features/crew/crew_screen.dart';
import 'package:rounds/features/event/event_screen.dart';
import 'package:rounds/features/home/home_screen.dart';
import 'package:rounds/features/manage/manage_screen.dart';
import 'package:rounds/features/photos/data/photos_pass.dart';
import 'package:rounds/features/photos/event/event_pages.dart';
import 'package:rounds/features/photos/event/event_photos_page.dart';
import 'package:rounds/features/settings/settings_screen.dart';

import '../../board_shots/board_world.dart';
import '../../support/app_harness.dart';
import '../../support/fake_chat_repository.dart';
import '../app_icon/app_icon_kit.dart';
import '../chat/crew_chat_kit.dart' show crewKey;
import '../events/events_support.dart' show central;
import '../photos/event/event_photos_kit.dart' show photosFrom;

/// As wide as the everyday phone, and tall enough that every list builds
/// to its end.
const _tall = Phone(
  'a very tall phone',
  Size(390, 6000),
  FakeViewPadding(top: 47, bottom: 34),
);

final _saysIt = RegExp(r'rounds\s*\+|\brenew', caseSensitive: false);

/// Everything the screen says: the words drawn and what a screen reader
/// hears.
List<String> _said(WidgetTester tester) => [
  for (final text in tester.widgetList<RichText>(find.byType(RichText)))
    text.text.toPlainText(),
  for (final node in find.semantics.byPredicate((_) => true).evaluate()) ...[
    node.label,
    node.value,
    node.hint,
    node.tooltip,
  ],
];

Iterable<String> _aboutPlus(WidgetTester tester) =>
    _said(tester).where(_saysIt.hasMatch);

void _expectNothing(WidgetTester tester, Type screen) {
  expect(find.byType(screen).hitTestable(at: Alignment.topLeft), findsWidgets);
  // The screen is there and was read.
  expect(_said(tester).length, greaterThan(10));
  expect(_aboutPlus(tester), isEmpty);
  _expectNoLock();
}

void _expectNoLock() => expect(
  find.byWidgetPredicate(
    (widget) => widget is AppIcon && widget.icon == AppIcons.lock,
  ),
  findsNothing,
);

/// Not on the screen, nor built and kept out of sight.
void _expectNowhere(Type widget) =>
    expect(find.byType(widget, skipOffstage: false), findsNothing);

void main() {
  /// The boards' world as [me], on an iPhone that can swap its icon, with
  /// Game night over a month ago. No group in it has Rounds+.
  Future<({BoardWorld world, String past})> open(
    WidgetTester tester, {
    TestPerson? me,
    PhotosPass? pass,
  }) async {
    final world = BoardWorld(me: me);
    final past = world.add(
      'Game night',
      central(const CalendarDay(2026, 10, 17), 19),
      place: 'Sam’s place',
    );
    if (pass != null) {
      world.photos
        ..passes = {world.groupId: pass}
        ..byEvent = {
          past: photosFrom(past, 3, [testPeople[0]]),
        };
    }
    world.chat =
        FakeChatRepository(
          caller: () => world.auth.current?.id,
          now: () => world.clock.now().toUtc(),
        )..addText(
          crewKey(world.groupId),
          authorId: testPeople[1].id,
          body: 'Who is in for the lake?',
          sentAt: world.clock.now().toUtc().subtract(const Duration(days: 1)),
        );
    await world.pump(
      tester,
      phone: _tall,
      overrides: appIconOn(FakePhoneAppIcon(), FakeAppIconRepository()),
    );
    return (world: world, past: past);
  }

  Future<void> go(WidgetTester tester, String path) async {
    GoRouter.of(tester.element(find.byType(AppTabBar))).go(path);
    await tester.pumpAndSettle();
  }

  // The owner, who could buy it, and a member.
  for (final (who, me) in [
    ('the owner', testPeople[0]),
    ('a member', testPeople[2]),
  ]) {
    testWidgets('a free group’s screens say nothing about Rounds+ to $who', (
      tester,
    ) async {
      final semantics = tester.ensureSemantics();
      final (:world, :past) = await open(tester, me: me);
      _expectNothing(tester, HomeScreen);

      await go(
        tester,
        AppRoutes.eventOn(AppRoutes.events, world.ids!.friendsgiving),
      );
      _expectNothing(tester, EventScreen);

      await go(tester, AppRoutes.eventOn(AppRoutes.events, past));
      expect(find.text('Game night'), findsWidgets);
      _expectNothing(tester, EventScreen);
      // A page waiting beside this one would say nothing yet.
      _expectNowhere(EventPages);
      _expectNowhere(EventPhotosPage);

      await go(tester, AppRoutes.crew);
      _expectNothing(tester, CrewScreen);

      await go(tester, AppRoutes.crewManage);
      expect(find.byType(ManageScreen), findsOneWidget);
      // The row's one word, drawn once and read out once, and no more.
      expect(_aboutPlus(tester), ['Rounds+', 'Rounds+']);
      _expectNoLock();
      expect(find.text(strings.photosAlbumTitle), findsNothing);
      expect(find.text(strings.groupThemeTitle), findsNothing);
      // Closed again: a tab keeps its page, and its words, behind the others.
      await go(tester, AppRoutes.crew);
      _expectNothing(tester, CrewScreen);

      await go(tester, AppRoutes.settingsOn(AppRoutes.home));
      _expectNothing(tester, SettingsScreen);
      expect(find.text(strings.settingsAppIcon), findsNothing);

      unawaited(
        GoRouter.of(
          tester.element(find.byType(AppTabBar)),
        ).push(AppRoutes.crewChatOn(AppRoutes.home, world.groupId)),
      );
      await tester.pumpAndSettle();
      expect(find.text('Who is in for the lake?'), findsWidgets);
      _expectNothing(tester, ChatScreen);
      semantics.dispose();
    });
  }

  testWidgets('the same look does find it, where a group whose Rounds+ ended '
      'is told', (tester) async {
    final semantics = tester.ensureSemantics();
    final (world: _, :past) = await open(
      tester,
      pass: PhotosPass(
        PhotosPassState.lapsed,
        endedAt: DateTime.utc(2026, 11, 1, 18),
      ),
    );
    await go(tester, AppRoutes.eventPhotosOn(AppRoutes.events, past));
    // Drawn, and read out.
    expect(_aboutPlus(tester).length, greaterThanOrEqualTo(2));
    semantics.dispose();
  });
}
