// Search piece 1 · Part B: the Events tab without and with the glass, and
// the search page before typing, while typing, loading, with results, one
// kind in full, more than it shows, nothing found, offline, a search that
// didn't load, at the largest text, and a place's sheet. Part C: the crew
// chat without and with the glass, its search's results, a message found
// in it and in an event's chat, and one that isn't there anymore.
import 'dart:async';

import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:rounds/core/theme/theme.dart';
import 'package:rounds/features/chat/chat_jump_glow.dart';
import 'package:rounds/features/search/search_body.dart';
import 'package:rounds/features/search/search_repository.dart';
import 'package:rounds/features/search/search_results.dart';

import '../features/search/found_chat_kit.dart';
import '../features/search/search_test_kit.dart';
import '../support/app_harness.dart';
import 'board_shot.dart';
import 'sprint_02_events_shots.dart' show still;

/// Search open over the Events tab in The Usuals, with the boards' finds
/// for "lake" and "lak".
Future<SearchWorld> _search(WidgetTester tester, {double textScale = 1}) async {
  final world = SearchWorld();
  final lake = lakeResults(world);
  world.search.answers['lake'] = lake;
  world.search.answers['lak'] = lake;
  world.search.answers['the'] = theResults();
  await world.openSearch(tester, textScale: textScale);
  return world;
}

/// [text] typed and answered, with the keyboard away.
Future<void> _typed(WidgetTester tester, String text) async {
  await typeSearch(tester, text);
  await still(tester);
}

/// The result saying [body] opened, the chat in and the message at its
/// brightest, a quarter of the way through its glow (Motion 77).
Future<void> _found(WidgetTester tester, String body) async {
  await tester.ensureVisible(resultOf(body));
  await tester.pumpAndSettle();
  await tester.tap(resultOf(body));
  await tester.pump();
  final glow = AppDurations.durationSlow * 2;
  var lit = 0;
  while (lit < 1) {
    await tester.pump(const Duration(milliseconds: 10));
    if (find.byType(ChatJumpGlow).evaluate().isEmpty) continue;
    if (glowOf(tester, body) > 0) lit++;
  }
  await tester.pump(glow * ChatReplyAmounts.glowPeakAt);
}

final search1Shots = [
  BoardShot(
    board: 'V2SearchHiddenEvents',
    dark: 'DarkV2SearchHiddenEvents',
    open: (tester) => SearchWorld(plus: false).openEvents(tester),
  ),
  BoardShot(
    board: 'V2SearchFromEvents',
    dark: 'DarkV2SearchFromEvents',
    open: (tester) => SearchWorld().openEvents(tester),
  ),
  BoardShot(
    board: 'V2SearchEmpty',
    dark: 'DarkV2SearchEmpty',
    open: (tester) async {
      await _search(tester);
      await still(tester);
    },
  ),
  BoardShot(
    board: 'V2SearchTyping',
    dark: 'DarkV2SearchTyping',
    open: (tester) async {
      await _search(tester);
      await _typed(tester, 'lak');
    },
  ),
  BoardShot(
    board: 'V2SearchLoading',
    dark: 'DarkV2SearchLoading',
    open: (tester) async {
      final world = await _search(tester);
      world.search.gate = Completer<void>();
      await tester.enterText(find.byType(EditableText), 'lake');
      // Typing rests, the search goes out, and the grey shapes come once
      // the wait has lasted. They pulse and never settle.
      await tester.pump(SearchAmounts.typingPause);
      await tester.pump(LoadingTiming.quietFor);
      await tester.pump(AppDurations.durationFast);
      FocusManager.instance.primaryFocus?.unfocus();
      await tester.pump();
    },
  ),
  BoardShot(
    board: 'V2SearchResults',
    dark: 'DarkV2SearchResults',
    open: (tester) async {
      await _search(tester);
      await _typed(tester, 'lake');
    },
  ),
  BoardShot(
    board: 'V2SearchAll',
    dark: 'DarkV2SearchAll',
    open: (tester) async {
      await _search(tester);
      await _typed(tester, 'lake');
      await tester.tap(find.text(strings.searchShowAll(8)));
      await tester.pumpAndSettle();
    },
  ),
  BoardShot(
    board: 'V2SearchMore',
    dark: 'DarkV2SearchMore',
    open: (tester) async {
      await _search(tester);
      await _typed(tester, 'the');
      await tester.tap(find.text(strings.searchShowAll(20)));
      await tester.pumpAndSettle();
      await tester.scrollUntilVisible(
        find.text(strings.searchNewestOnly(20)),
        AppSizes.tapMin * 4,
        scrollable: find.descendant(
          of: find.byType(SearchBody),
          matching: find.byType(Scrollable),
        ),
      );
      await tester.pumpAndSettle();
    },
  ),
  BoardShot(
    board: 'V2SearchNothing',
    dark: 'DarkV2SearchNothing',
    open: (tester) async {
      await _search(tester);
      await _typed(tester, 'lkae');
    },
  ),
  BoardShot(
    board: 'V2SearchOffline',
    dark: 'DarkV2SearchOffline',
    open: (tester) async {
      final world = await _search(tester);
      world.board.online.online = false;
      await tester.pumpAndSettle();
      await _typed(tester, 'lake');
    },
  ),
  BoardShot(
    board: 'V2SearchFailed',
    dark: 'DarkV2SearchFailed',
    open: (tester) async {
      final world = await _search(tester);
      world.search.problem = SearchProblem.failed;
      await _typed(tester, 'lake');
    },
  ),
  BoardShot(
    board: 'V2SearchLarge',
    dark: 'DarkV2SearchLarge',
    open: (tester) async {
      // The board's two events, and nothing else found.
      final world = await _search(tester, textScale: largestTextScale);
      final lake = world.search.answers['lake']!;
      world.search.answers['lake'] = SearchResults(
        events: lake.events.take(2).toList(),
      );
      await _typed(tester, 'lake');
    },
  ),
  BoardShot(
    board: 'V2SearchPlace',
    dark: 'DarkV2SearchPlace',
    open: (tester) async {
      await _search(tester);
      await _typed(tester, 'lake');
      await tester.tap(find.text('412 Shore Road, Springfield'));
      await tester.pumpAndSettle();
    },
  ),
  BoardShot(
    board: 'V2SearchHiddenChat',
    dark: 'DarkV2SearchHiddenChat',
    open: (tester) => FoundWorld(plus: false).openCrewChatFromCrew(tester),
  ),
  BoardShot(
    board: 'V2SearchFromChat',
    dark: 'DarkV2SearchFromChat',
    open: (tester) => FoundWorld().openCrewChatFromCrew(tester),
  ),
  BoardShot(
    board: 'V2SearchResultsChat',
    dark: 'DarkV2SearchResultsChat',
    open: (tester) async {
      await FoundWorld().findLake(tester, fromCrewChat: true);
      await still(tester);
    },
  ),
  BoardShot(
    board: 'V2SearchFoundCrew',
    dark: 'DarkV2SearchFoundCrew',
    open: (tester) async {
      await FoundWorld().findLake(tester);
      await _found(tester, lakeDayWords);
      expect(toNewest, findsOneWidget);
    },
  ),
  BoardShot(
    board: 'V2SearchFoundEvent',
    dark: 'DarkV2SearchFoundEvent',
    open: (tester) async {
      await FoundWorld().findLake(tester);
      await _found(tester, plungeWords);
    },
  ),
  BoardShot(
    board: 'V2SearchGone',
    dark: 'DarkV2SearchGone',
    open: (tester) async {
      final world = FoundWorld();
      await world.findLake(tester);
      await still(tester);
      world.chat.hidden.add('m3');
      await tester.tap(resultOf(lakeDayWords));
      await tester.pump();
      await tester.pump(AppDurations.durationSlow);
    },
  ),
];
