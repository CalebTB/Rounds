// The search page's state (plan, Decided 15 and 17; Motion 76's build
// notes): nothing under two letters, a short pause before a search, old
// results up until the new ones land, stale answers dropped, a search
// that waits for the connection, and Rounds+ ending.
import 'dart:async';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:rounds/core/connectivity/connectivity_providers.dart';
import 'package:rounds/core/theme/theme.dart';
import 'package:rounds/features/events/event.dart';
import 'package:rounds/features/search/search_providers.dart';
import 'package:rounds/features/search/search_repository.dart';
import 'package:rounds/features/search/search_results.dart';
import 'package:rounds/features/search/search_state.dart';

import '../../support/fake_online_status.dart';
import '../../support/fake_search_repository.dart';

const group = 'group-1';

SearchResults eventsNamed(List<String> titles) => SearchResults(
  events: [
    for (final title in titles)
      FoundEvent(id: title, title: title, status: EventStatus.scheduled),
  ],
);

void main() {
  late FakeSearchRepository search;
  late FakeOnlineStatus online;
  late ProviderContainer container;

  setUp(() {
    search = FakeSearchRepository(
      answers: {
        'la': eventsNamed(['Lake day', 'Lantern walk']),
        'lake': eventsNamed(['Lake day']),
      },
    );
    online = FakeOnlineStatus();
    container = ProviderContainer(
      overrides: [
        searchRepositoryProvider.overrideWithValue(search),
        onlineStatusProvider.overrideWithValue(online),
      ],
    );
    addTearDown(container.dispose);
  });

  /// Opens the page's state, inside the test's own clock: the page keeps
  /// both alive while it is open.
  void open() {
    container.listen(searchControllerProvider(group), (_, _) {});
    container.listen(isOnlineProvider, (_, _) {});
  }

  SearchState state() => container.read(searchControllerProvider(group));
  void type(String text) =>
      container.read(searchControllerProvider(group).notifier).type(text);

  /// Typing rests, and what was asked is answered.
  Future<void> rest(WidgetTester tester) async {
    await tester.pump(SearchAmounts.typingPause);
    await tester.pump();
  }

  testWidgets('one letter asks nothing', (tester) async {
    open();
    type('l');
    await rest(tester);

    expect(search.asked, isEmpty);
    expect(state().phase, SearchPhase.idle);
    expect(state().results, isNull);
  });

  testWidgets('two letters are searched for once typing rests', (tester) async {
    open();
    type(' la ');
    expect(state().phase, SearchPhase.waiting);
    await tester.pump(SearchAmounts.typingPause ~/ 2);
    expect(search.asked, isEmpty);

    await rest(tester);

    expect(search.asked, [(groupId: group, query: 'la')]);
    expect(state().phase, SearchPhase.found);
    expect(state().results!.events, hasLength(2));
    expect(state().answered, ' la ');
  });

  testWidgets('typing on before the pause asks only for the last', (
    tester,
  ) async {
    open();
    type('la');
    await tester.pump(SearchAmounts.typingPause ~/ 2);
    type('lak');
    await tester.pump(SearchAmounts.typingPause ~/ 2);
    type('lake');
    await rest(tester);

    expect(search.asked.map((asked) => asked.query), ['lake']);
    expect(state().results!.events.single.title, 'Lake day');
  });

  testWidgets('old results stay up until the new ones land', (tester) async {
    open();
    type('la');
    await rest(tester);
    search.gate = Completer<void>();

    type('lake');
    await rest(tester);
    expect(state().phase, SearchPhase.waiting);
    expect(state().results!.events, hasLength(2));
    expect(state().answered, 'la');

    search.gate!.complete();
    await tester.pump();
    expect(state().phase, SearchPhase.found);
    expect(state().results!.events, hasLength(1));
    expect(state().answered, 'lake');
  });

  testWidgets('an answer to an older search is dropped', (tester) async {
    open();
    final first = search.gates['la'] = Completer<void>();
    final second = search.gates['lake'] = Completer<void>();
    type('la');
    await rest(tester);
    type('lake');
    await rest(tester);
    expect(search.asked, hasLength(2));

    second.complete();
    await tester.pump();
    first.complete();
    await tester.pump();

    expect(state().answered, 'lake');
    expect(state().results!.events.single.title, 'Lake day');
  });

  testWidgets(
    'back to one letter keeps what was found; an empty field starts over',
    (tester) async {
      open();
      type('la');
      await rest(tester);

      type('l');
      await rest(tester);
      expect(search.asked, hasLength(1));
      expect(state().results!.events, hasLength(2));

      type('');
      expect(state(), const SearchState());
      await rest(tester);
      expect(search.asked, hasLength(1));
    },
  );

  testWidgets('a search that fails can be tried again', (tester) async {
    open();
    search.problem = SearchProblem.failed;
    type('lake');
    await rest(tester);
    expect(state().phase, SearchPhase.failed);
    expect(state().results, isNull);
    expect(state().query, 'lake');

    search.problem = null;
    unawaited(container.read(searchControllerProvider(group).notifier).retry());
    await tester.pump();

    expect(search.asked, hasLength(2));
    expect(state().phase, SearchPhase.found);
    expect(state().results!.events, hasLength(1));
  });

  testWidgets('with no connection the search waits, and goes when it is back', (
    tester,
  ) async {
    open();
    await tester.pump();
    online.online = false;
    await tester.pump();

    type('lake');
    await rest(tester);
    expect(search.asked, isEmpty);
    expect(state().phase, SearchPhase.waiting);
    expect(state().query, 'lake');

    online.online = true;
    await tester.pump();
    await tester.pump();

    expect(search.asked.map((asked) => asked.query), ['lake']);
    expect(state().phase, SearchPhase.found);
  });

  testWidgets('the server saying the group has no Rounds+ closes search', (
    tester,
  ) async {
    open();
    search.problem = SearchProblem.plusOnly;
    type('lake');
    await rest(tester);

    expect(state().closed, isTrue);
    expect(state().phase, isNot(SearchPhase.failed));
  });

  testWidgets('one kind shows in full until told otherwise or typed over', (
    tester,
  ) async {
    open();
    type('la');
    await rest(tester);
    final controller = container.read(searchControllerProvider(group).notifier);

    controller.showAll(SearchKind.events);
    expect(state().all, SearchKind.events);
    controller.showFewer();
    expect(state().all, isNull);

    controller.showAll(SearchKind.events);
    type('lake');
    expect(state().all, isNull);
    await rest(tester);
  });
}
