// The search page (search-1 Builds 2 and 3, Decided 14 to 17): what it
// shows before typing, three of each kind with Show all, nothing found,
// offline, a search that didn't load, a place's sheet, an event opened
// over the results, and closing when Rounds+ ends.
import 'package:flutter/semantics.dart';
import 'package:material_ui/material_ui.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:rounds/core/maps/maps_app.dart';
import 'package:rounds/core/widgets/toast/toast_view.dart';
import 'package:rounds/core/widgets/widgets.dart';
import 'package:rounds/features/event/event_screen.dart';
import 'package:rounds/features/events/events_screen.dart';
import 'package:rounds/features/search/found_event_row.dart';
import 'package:rounds/features/search/found_message_row.dart';
import 'package:rounds/features/search/found_place_row.dart';
import 'package:rounds/features/search/search_field.dart';
import 'package:rounds/features/search/search_intro.dart';
import 'package:rounds/features/search/search_place_sheet.dart';
import 'package:rounds/features/search/search_repository.dart';
import 'package:rounds/features/search/search_results.dart';
import 'package:rounds/features/search/search_section.dart';

import '../../support/app_harness.dart';
import 'search_test_kit.dart';

/// Search open over the Events tab, finding the boards' "lake".
Future<SearchWorld> openLake(
  WidgetTester tester, {
  Phone phone = everydayPhone,
  double textScale = 1,
}) async {
  final world = SearchWorld();
  world.search.answers['lake'] = lakeResults(world);
  world.search.answers['the'] = theResults();
  await world.openSearch(tester, phone: phone, textScale: textScale);
  return world;
}

/// The field's own text input.
final Finder input = find.descendant(
  of: find.byType(SearchField),
  matching: find.byType(EditableText),
);

/// The headings on the page, top to bottom.
List<String> headings(WidgetTester tester) => [
  for (final heading in tester.widgetList<SearchSectionHeading>(
    find.byType(SearchSectionHeading),
  ))
    heading.title,
];

void main() {
  testWidgets('opens on what it finds, with the field taking typing at once', (
    tester,
  ) async {
    final world = await openLake(tester);

    expect(find.text(strings.searchFieldHint('The Usuals')), findsOneWidget);
    expect(tester.widget<EditableText>(input).focusNode.hasFocus, isTrue);
    expect(find.byType(SearchIntro), findsOneWidget);
    expect(find.text(strings.searchIntroEvents), findsOneWidget);
    expect(find.text(strings.searchIntroMessages), findsOneWidget);
    expect(find.text(strings.searchIntroPlaces), findsOneWidget);
    // No recent searches, and nothing asked yet.
    expect(world.search.asked, isEmpty);
  });

  testWidgets('one letter finds nothing yet; the second one searches', (
    tester,
  ) async {
    final world = await openLake(tester);

    await typeSearch(tester, 'l');
    expect(world.search.asked, isEmpty);
    expect(find.byType(SearchIntro), findsOneWidget);

    await typeSearch(tester, 'la');
    expect(world.search.asked, [(groupId: world.groupId, query: 'la')]);
  });

  testWidgets('shows three of each kind, events first, with what matched', (
    tester,
  ) async {
    await openLake(tester);
    await typeSearch(tester, 'lake');

    expect(headings(tester), [
      strings.searchKindEvents,
      strings.searchKindMessages,
      strings.searchKindPlaces,
    ]);
    expect(find.byType(FoundEventRow), findsNWidgets(3));
    expect(find.text(strings.searchShowAll(5)), findsOneWidget);
    expect(find.text(strings.searchShowAll(8)), findsOneWidget);

    // The cancelled one keeps its chip, and each row says its day and
    // place.
    expect(find.text(strings.eventChipCancelled), findsOneWidget);
    expect(
      find.bySemanticsLabel(RegExp('Fri, Jan 1 · Pine Lake')),
      findsOneWidget,
    );
    expect(find.bySemanticsLabel(RegExp('^Lake day')), findsOneWidget);

    await tester.dragUntilVisible(
      find.byType(FoundPlaceRow).last,
      find.byType(ListView),
      const Offset(0, -200),
    );
    await tester.pumpAndSettle();
    expect(find.byType(FoundPlaceRow), findsNWidgets(2));
    expect(find.text(strings.searchPlaceEvents(2)), findsOneWidget);
    expect(find.text(strings.searchPlaceEvents(1)), findsOneWidget);
  });

  testWidgets('a message says who wrote it, when and where', (tester) async {
    await openLake(tester);
    await typeSearch(tester, 'lake');

    expect(find.byType(FoundMessageRow), findsNWidgets(3));
    expect(
      find.bySemanticsLabel(
        strings.searchMessageSpoken(
          'Riley',
          '12:22 PM',
          'Lake day before it gets cold?',
          strings.searchMessageCrewChat,
        ),
      ),
      findsOneWidget,
    );
    expect(
      find.bySemanticsLabel(
        strings.searchMessageSpoken(
          'Taylor',
          'Tuesday',
          'I am not getting in that lake in January. I’ll hold the towels.',
          'Polar plunge',
        ),
      ),
      findsOneWidget,
    );
  });

  testWidgets('Show all shows one kind in full, and Show fewer goes back', (
    tester,
  ) async {
    await openLake(tester);
    await typeSearch(tester, 'lake');

    await tester.tap(find.text(strings.searchShowAll(8)));
    await tester.pumpAndSettle();

    expect(headings(tester), [strings.searchKindMessages]);
    expect(find.byType(FoundEventRow), findsNothing);
    // Your own message reads "You".
    expect(find.text(strings.searchMessageYou), findsOneWidget);
    // Eight were found and that is all there are: no line about more.
    expect(find.text(strings.searchNewestOnly(8)), findsNothing);

    await tester.tap(find.text(strings.searchShowFewer));
    await tester.pumpAndSettle();
    expect(headings(tester).first, strings.searchKindEvents);
    expect(find.byType(FoundEventRow), findsNWidgets(3));
  });

  testWidgets('says when it shows only the newest twenty', (tester) async {
    await openLake(tester);
    await typeSearch(tester, 'the');

    expect(find.text(strings.searchNewestOnly(20)), findsNothing);
    await tester.tap(find.text(strings.searchShowAll(20)));
    await tester.pumpAndSettle();
    await tester.dragUntilVisible(
      find.text(strings.searchNewestOnly(20)),
      find.byType(ListView),
      const Offset(0, -400),
    );

    expect(find.text(strings.searchNewestOnly(20)), findsOneWidget);
  });

  testWidgets('says so when nothing is found', (tester) async {
    await openLake(tester);
    await typeSearch(tester, 'lkae');

    expect(find.text(strings.searchNothingTitle('lkae')), findsOneWidget);
    expect(find.text(strings.searchNothingBody), findsOneWidget);
  });

  testWidgets('a search that didn’t load can be tried again', (tester) async {
    final world = await openLake(tester);
    world.search.problem = SearchProblem.failed;
    await typeSearch(tester, 'lake');

    expect(find.text(strings.searchFailedTitle), findsOneWidget);
    expect(tester.widget<EditableText>(input).controller.text, 'lake');

    world.search.problem = null;
    await tester.tap(find.text(strings.searchFailedRetry));
    await tester.pumpAndSettle();

    expect(find.text(strings.searchFailedTitle), findsNothing);
    expect(find.byType(FoundEventRow), findsNWidgets(3));
  });

  testWidgets('with no connection it waits, and searches when it is back', (
    tester,
  ) async {
    final world = await openLake(tester);
    world.board.online.online = false;
    await tester.pumpAndSettle();
    await typeSearch(tester, 'lake');

    expect(find.text(strings.offlineBannerTitle), findsOneWidget);
    expect(find.text(strings.searchOfflineTitle), findsOneWidget);
    expect(world.search.asked, isEmpty);
    expect(tester.widget<EditableText>(input).controller.text, 'lake');

    world.board.online.online = true;
    await tester.pumpAndSettle();

    expect(find.text(strings.searchOfflineTitle), findsNothing);
    expect(find.byType(FoundEventRow), findsNWidgets(3));
  });

  testWidgets('Clear empties the field and starts over', (tester) async {
    await openLake(tester);
    await typeSearch(tester, 'lake');
    expect(find.bySemanticsLabel(strings.searchClear), findsOneWidget);

    await tester.tap(find.bySemanticsLabel(strings.searchClear));
    await tester.pumpAndSettle();

    expect(tester.widget<EditableText>(input).controller.text, isEmpty);
    expect(find.byType(SearchIntro), findsOneWidget);
    expect(find.bySemanticsLabel(strings.searchClear), findsNothing);
    expect(tester.widget<EditableText>(input).focusNode.hasFocus, isTrue);
  });

  testWidgets('Cancel goes back to the Events tab, and search starts empty', (
    tester,
  ) async {
    await openLake(tester);
    await typeSearch(tester, 'lake');

    await tester.tap(find.text(strings.searchCancel));
    await tester.pumpAndSettle();

    expect(searchPage, findsNothing);
    expect(find.byType(EventsScreen), findsOneWidget);

    await tester.tap(glass);
    await tester.pumpAndSettle();
    expect(tester.widget<EditableText>(input).controller.text, isEmpty);
    expect(find.byType(SearchIntro), findsOneWidget);
  });

  testWidgets('an event opens over the results, and Back returns to them', (
    tester,
  ) async {
    await openLake(tester);
    await typeSearch(tester, 'lake');

    await tester.tap(find.byType(FoundEventRow).first);
    await tester.pumpAndSettle();

    final page = find.byType(EventScreen);
    expect(page, findsOneWidget);
    expect(
      find.descendant(of: page, matching: find.text('Polar plunge')),
      findsWidgets,
    );
    final back = find.descendant(
      of: find.descendant(of: page, matching: find.byType(AppTopBar)),
      matching: find.text(strings.searchBack),
    );
    expect(back, findsOneWidget);

    await tester.tap(back);
    await tester.pumpAndSettle();

    expect(find.byType(EventScreen), findsNothing);
    expect(searchPage, findsOneWidget);
    expect(tester.widget<EditableText>(input).controller.text, 'lake');
    expect(find.byType(FoundEventRow), findsNWidgets(3));
  });

  testWidgets('a screen reader hears what came of a search', (tester) async {
    final handle = tester.ensureSemantics();
    final world = await openLake(tester);
    SemanticsNode node(String words) =>
        tester.getSemantics(find.text(words, skipOffstage: false).last);
    Matcher said({required bool live}) =>
        isSemantics(isHeader: true, isLiveRegion: live);

    // Results: their first heading, and only that one.
    await typeSearch(tester, 'lake');
    expect(node(strings.searchKindEvents.toUpperCase()), said(live: true));
    expect(node(strings.searchKindMessages.toUpperCase()), said(live: false));

    await typeSearch(tester, 'zebra');
    expect(node(strings.searchNothingTitle('zebra')), said(live: true));

    world.search.problem = SearchProblem.failed;
    await typeSearch(tester, 'jetty');
    expect(node(strings.searchFailedTitle), said(live: true));
    handle.dispose();
  });

  testWidgets('a place opens a sheet with Directions and the latest event', (
    tester,
  ) async {
    final world = await openLake(tester);
    await typeSearch(tester, 'lake');
    await tester.dragUntilVisible(
      find.byType(FoundPlaceRow).first,
      find.byType(ListView),
      const Offset(0, -200),
    );
    await tester.pumpAndSettle();

    await tester.tap(find.byType(FoundPlaceRow).first);
    await tester.pumpAndSettle();

    final sheet = find.byType(SearchPlaceSheet);
    expect(sheet, findsOneWidget);
    expect(find.text(strings.searchPlaceLatest.toUpperCase()), findsOneWidget);
    expect(
      find.descendant(of: sheet, matching: find.text('Polar plunge')),
      findsOneWidget,
    );
    expect(
      find.text('Fri, Jan 1 · 9 AM · ${strings.searchPlaceMore(1)}'),
      findsOneWidget,
    );

    // Directions goes to the phone's maps app, with the way there.
    await tester.tap(find.text(strings.searchPlaceDirections));
    await tester.pumpAndSettle();
    await tester.tap(find.text(strings.eventMapsAppleMaps));
    await tester.pumpAndSettle();
    expect(world.maps.opened, [
      (
        app: MapsApp.appleMaps,
        address: '412 Shore Road, Springfield',
        directions: true,
      ),
    ]);

    // The latest event opens over the search, the sheet gone.
    await tester.tap(
      find.descendant(of: sheet, matching: find.text('Polar plunge')),
    );
    await tester.pumpAndSettle();
    expect(find.byType(SearchPlaceSheet), findsNothing);
    expect(find.byType(EventScreen), findsOneWidget);
  });

  testWidgets('a place with no address has no Directions', (tester) async {
    final world = SearchWorld();
    final lake = lakeResults(world);
    world.search.answers['pine'] = SearchResults(
      places: [
        FoundPlace(
          placeName: 'Pine Lake',
          eventCount: 1,
          lastEventId: lake.events.first.id,
          lastStart: lake.events.first.start,
        ),
      ],
    );
    await world.openSearch(tester);
    await typeSearch(tester, 'pine');

    await tester.tap(find.byType(FoundPlaceRow));
    await tester.pumpAndSettle();

    expect(find.byType(SearchPlaceSheet), findsOneWidget);
    expect(find.text(strings.searchPlaceDirections), findsNothing);
    expect(find.text('Fri, Jan 1 · 9 AM'), findsOneWidget);
  });

  testWidgets(
    'when the server says the group has no Rounds+, search closes with no word',
    (tester) async {
      final world = await openLake(tester);
      final reads = world.limits.reads.length;
      // Rounds+ ran out: nothing told the phone, and the server refuses.
      world.limits.byGroup[world.groupId] = fakeFreeGroupLimits;
      world.search.problem = SearchProblem.plusOnly;

      await typeSearch(tester, 'lake');

      expect(searchPage, findsNothing);
      expect(find.byType(EventsScreen), findsOneWidget);
      expect(find.text(strings.searchFailedTitle), findsNothing);
      expect(find.byType(AppToastView), findsNothing);
      // The limits were read again, and the glass is gone with Rounds+.
      expect(world.limits.reads.length, greaterThan(reads));
      expect(glass, findsNothing);
    },
  );

  testWidgets('search closes when Rounds+ ends while it is open', (
    tester,
  ) async {
    final world = await openLake(tester);
    await typeSearch(tester, 'lake');

    world.setPlus(false);
    await tester.pumpAndSettle();

    expect(searchPage, findsNothing);
    expect(find.byType(EventsScreen), findsOneWidget);
    expect(glass, findsNothing);
    expect(find.byType(AppToastView), findsNothing);
  });

  for (final phone in [smallestPhone, largestPhone]) {
    for (final textScale in phoneTextScales) {
      testWidgets(
        'holds on ${phone.size.width.round()} wide at $textScale times the text',
        (tester) async {
          await openLake(tester, phone: phone, textScale: textScale);
          expect(tester.takeException(), isNull);

          await typeSearch(tester, 'lake');
          expect(tester.takeException(), isNull);
          expect(find.byType(FoundEventRow), findsWidgets);

          // Every row to the last place, then a place's sheet.
          await tester.dragUntilVisible(
            find.byType(FoundPlaceRow).first,
            find.byType(ListView),
            const Offset(0, -200),
            maxIteration: 200,
          );
          await tester.pumpAndSettle();
          expect(tester.takeException(), isNull);
          await tester.tap(find.byType(FoundPlaceRow).first);
          await tester.pumpAndSettle();
          expect(find.byType(SearchPlaceSheet), findsOneWidget);
          expect(tester.takeException(), isNull);
          await tester.tapAt(const Offset(10, 10));
          await tester.pumpAndSettle();

          await typeSearch(tester, 'lkae');
          expect(find.text(strings.searchNothingTitle('lkae')), findsOneWidget);
          expect(tester.takeException(), isNull);
        },
      );
    }
  }
}
