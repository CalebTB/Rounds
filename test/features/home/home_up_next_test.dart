// Home once events come in (MvpHome, MvpHomeLoading, MvpHomeError): the
// new group's steps until the first event exists, then the soonest event
// as Up next with the next ones under Coming up (Sprint 5), and "No plans
// yet" once every event is over (Sprint 2, decision 9), on fake
// repositories through the real app.
import 'dart:async';

import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:rounds/core/auth/stand_in/test_people.dart';
import 'package:rounds/core/clock/calendar_day.dart';
import 'package:rounds/core/navigation/app_routes.dart';
import 'package:rounds/core/theme/theme.dart';
import 'package:rounds/core/widgets/widgets.dart';
import 'package:rounds/features/events/event_start.dart';
import 'package:rounds/features/events/events_failure.dart';
import 'package:rounds/features/events/no_plans_state.dart';
import 'package:rounds/features/events/rsvp_response.dart';
import 'package:rounds/features/home/home_skeleton.dart';
import 'package:rounds/features/home/up_next_card.dart';
import 'package:rounds/features/home/up_next_footer.dart';
import 'package:rounds/features/home/up_next_skeleton.dart';

import '../../support/app_harness.dart';
import '../../support/fake_time_zone.dart';
import '../../support/real_font.dart';
import '../../support/router_path.dart';
import '../events/events_support.dart';
import 'home_support.dart';

/// The board's Up next (MvpHome): Friendsgiving today at 5 at Jordan's,
/// Sam going, and a later event.
EventsWorld friendsgiving({RsvpResponse? samSays = RsvpResponse.going}) {
  final world = EventsWorld.of(sam, [sam, jordan, alex, riley]);
  world
    ..add(
      'Pizza + Mario Kart',
      central(december(3), 19),
      answers: {sam: RsvpResponse.going},
    )
    ..add(
      'Friendsgiving',
      central(saturday, 17),
      place: 'Jordan’s place',
      host: jordan,
      answers: {
        jordan: RsvpResponse.going,
        alex: RsvpResponse.going,
        riley: RsvpResponse.maybe,
        sam: ?samSays,
      },
    );
  return world;
}

final upNext = find.byType(UpNextCard);

/// Up next's words, without the choices under them.
final upNextBody = find.byType(UpNextCardBody);

/// Up next's text [text].
Finder inUpNext(String text) =>
    find.descendant(of: upNext, matching: find.text(text));

AppChip upNextChip(WidgetTester tester) => tester.widget<AppChip>(
  find.descendant(of: upNext, matching: find.byType(AppChip)),
);

Future<void> pullDown(WidgetTester tester, Finder from) async {
  await tester.fling(from, const Offset(0, 500), 1000);
  await tester.pumpAndSettle();
}

void main() {
  setUpAll(loadRoboto);

  testWidgets('with events coming, Home is Up next: the large coral tile, '
      'the title, the time and place, who is going and your answer '
      '(MvpHome), with the next one under Coming up', (tester) async {
    final semantics = tester.ensureSemantics();
    await friendsgiving().pump(tester);

    expect(upNext, findsOneWidget);
    expect(onHome(strings.homeUpNext.toUpperCase()), findsOneWidget);
    expect(onHome('Friendsgiving'), findsOneWidget);
    expect(onHome('5 PM · Jordan’s place'), findsOneWidget);
    expect(onHome('3 going'), findsOneWidget);
    // The later one is under Coming up, not in Up next (Sprint 5).
    expect(onHome('Pizza + Mario Kart'), findsOneWidget);
    expect(inUpNext('Pizza + Mario Kart'), findsNothing);

    // The new group's card and steps are gone.
    expect(onHome(strings.homeNewGetStarted), findsNothing);
    expect(onHome(usuals), findsNothing);
    expect(onHome(strings.homeNewYourGroup.toUpperCase()), findsNothing);

    final tile = tester.widget<DateTile>(
      find.descendant(of: upNext, matching: find.byType(DateTile)),
    );
    expect((tile.size, tile.state), (DateTileSize.large, DateTileState.upNext));
    expect(tile.day, saturday);

    // Who is going, in the order they answered, in their own colours.
    final stack = tester.widget<AppAvatarStack>(
      find.descendant(of: upNext, matching: find.byType(AppAvatarStack)),
    );
    expect(stack.size, AvatarSize.xs);
    expect(stack.people.map((p) => (p.name, p.color)), [
      ('Jordan', AvatarColor.forPerson(jordan.id)),
      ('Alex', AvatarColor.forPerson(alex.id)),
      ('Sam', AvatarColor.forPerson(sam.id)),
    ]);

    // Your Going: the standard chip, with the check (MvpHome).
    final chip = upNextChip(tester);
    expect(
      (chip.label, chip.tone, chip.compact, chip.showCheck),
      (strings.eventChipGoing, AppChipTone.positive, false, true),
    );

    // Its words are heard as one button, the day first.
    final heard = tester
        .getSemantics(
          find.descendant(of: upNext, matching: find.byType(MergeSemantics)),
        )
        .getSemanticsData();
    expect(heard.label, startsWith('Saturday, November 28\n'));
    expect(heard.label, contains('Friendsgiving'));
    expect(heard.label, contains('3 going'));
    expect(heard.flagsCollection.isButton, isTrue);

    // The bell, then the "+" (Sprint 6).
    final icons = find.descendant(
      of: find.byType(AppTopBar),
      matching: find.byType(AppIconButton),
    );
    expect(
      tester.widgetList<AppIconButton>(icons).map((button) => button.icon),
      [AppIcons.bell, AppIcons.plus],
    );
    semantics.dispose();
  });

  testWidgets('with more going, three faces and the count, no "+N", as '
      'MvpHome draws eight going', (tester) async {
    final world = EventsWorld.of(sam, testPeople);
    world.add(
      'Friendsgiving',
      central(saturday, 17),
      answers: {
        for (final person in testPeople.skip(1)) person: RsvpResponse.going,
      },
    );
    await world.pump(tester);
    final stack = tester.widget<AppAvatarStack>(
      find.descendant(of: upNext, matching: find.byType(AppAvatarStack)),
    );
    expect(stack.people.map((p) => p.name), ['Jordan', 'Alex', 'Riley']);
    expect(onHome('6 going'), findsOneWidget);
    expect(
      find.descendant(of: upNext, matching: find.textContaining('+')),
      findsNothing,
    );
  });

  testWidgets('waiting on you, the chip reads Reply, not tapped, with the '
      'three choices inside the card (Sprint 5)', (tester) async {
    await friendsgiving(samSays: null).pump(tester);
    final chip = upNextChip(tester);
    expect(
      (chip.label, chip.tone, chip.showCheck, chip.onTap),
      (strings.eventChipReply, AppChipTone.needsYou, false, null),
    );
    // The soonest is coral whatever your answer.
    expect(
      tester
          .widget<DateTile>(
            find.descendant(of: upNext, matching: find.byType(DateTile)),
          )
          .state,
      DateTileState.upNext,
    );
    // The three choices inside the card, nothing picked.
    final choice = find.descendant(
      of: upNext,
      matching: find.byType(AppChoice<RsvpResponse>),
    );
    expect(choice, findsOneWidget);
    expect(tester.widget<AppChoice<RsvpResponse>>(choice).picked, isNull);
    expect(inUpNext(strings.eventRsvpMaybe), findsOneWidget);
    expect(inUpNext(strings.homeRsvpCant), findsOneWidget);
  });

  testWidgets('Maybe and Can\'t go show as chips too', (tester) async {
    for (final (answer, label, tone) in [
      (RsvpResponse.maybe, strings.eventChipMaybe, AppChipTone.pending),
      (RsvpResponse.no, strings.eventChipCantGo, AppChipTone.neutral),
    ]) {
      await tester.pumpWidget(const SizedBox.shrink());
      await friendsgiving(samSays: answer).pump(tester);
      final chip = upNextChip(tester);
      expect((chip.label, chip.tone, chip.showCheck), (label, tone, false));
    }
  });

  testWidgets('nobody going: no footer, and the chip sits beside the title '
      'and time, as on the Events cards (decision 34); an all-day event with '
      'no place has no details line', (tester) async {
    final world = EventsWorld.of(sam, [sam, jordan])
      ..add('Cabin weekend', StartsOn(december(4)));
    await world.pump(tester);
    expect(
      find.descendant(of: upNext, matching: find.byType(AppAvatarStack)),
      findsNothing,
    );
    expect(find.byType(UpNextFooter), findsNothing);
    final words = [
      for (final t in tester.widgetList<Text>(
        find.descendant(of: upNextBody, matching: find.byType(Text)),
      ))
        t.data,
    ];
    expect(words, [
      strings.homeUpNext.toUpperCase(),
      'Cabin weekend',
      strings.eventChipReply,
      'FRI',
      '4',
    ]);
    final card = tester.getRect(upNext);
    final body = tester.getRect(upNextBody);
    final chip = tester.getRect(
      find.descendant(of: upNext, matching: find.byType(AppChip)),
    );
    final title = tester.getRect(
      find.descendant(of: upNext, matching: find.text('Cabin weekend')),
    );
    final tile = tester.getRect(
      find.descendant(of: upNext, matching: find.byType(DateTile)),
    );
    // At the end of the top row, level with the tile, nothing under it.
    expect(card.right - chip.right, closeTo(AppSpacing.space4, 0.5));
    expect(chip.left, greaterThan(title.left));
    expect(chip.bottom, lessThanOrEqualTo(tile.bottom));
    expect(body.bottom, closeTo(tile.bottom, 0.5));
    // Waiting on you: the choices under it, then the card's edge.
    final choice = tester.getRect(
      find.descendant(
        of: upNext,
        matching: find.byType(AppChoice<RsvpResponse>),
      ),
    );
    expect(choice.top - tile.bottom, closeTo(AppSpacing.space4, 0.5));
    expect(card.bottom - choice.bottom, closeTo(AppSpacing.space4, 0.5));
  });

  testWidgets('once someone is going, the footer with the faces and "N '
      'going" comes back, the chip in it', (tester) async {
    final world = EventsWorld.of(sam, [sam, jordan])
      ..add(
        'Cabin weekend',
        StartsOn(december(4)),
        answers: {jordan: RsvpResponse.going},
      );
    await world.pump(tester);
    final footer = find.byType(UpNextFooter);
    expect(footer, findsOneWidget);
    expect(
      find.descendant(of: footer, matching: find.byType(AppChip)),
      findsOneWidget,
    );
    expect(
      find.descendant(of: footer, matching: find.text('1 going')),
      findsOneWidget,
    );
  });

  testWidgets('Up next is the soonest: an all-day event before a timed one '
      'that day', (tester) async {
    final world = EventsWorld.of(sam, [sam, jordan])
      ..add('Dinner', central(december(2), 19))
      ..add('Day trip', StartsOn(december(2)), place: 'The coast');
    await world.pump(tester);
    expect(inUpNext('Day trip'), findsOneWidget);
    expect(inUpNext('The coast'), findsOneWidget);
    expect(inUpNext('Dinner'), findsNothing);
  });

  testWidgets('a phone set to Eastern shows 9 PM for an event made at 8 PM '
      'Central (Done when)', (tester) async {
    final world = EventsWorld.of(sam, [sam, jordan])
      ..add('Swap', central(december(19), 20), place: 'Priya’s');
    await world.pump(tester, zone: FakeTimeZone.eastern);
    expect(onHome('9 PM · Priya’s'), findsOneWidget);
  });

  testWidgets('every event over: Home shows No plans yet, naming the group, '
      'not the new group\'s steps (decision 9)', (tester) async {
    final world = EventsWorld.of(sam, [sam, jordan])
      ..add('Last night', central(const CalendarDay(2026, 11, 27), 20));
    await world.pump(tester);

    expect(find.byType(NoPlansState), findsOneWidget);
    expect(onHome(strings.eventsEmptyTitle), findsOneWidget);
    expect(onHome(strings.eventsEmptyMessage(usuals)), findsOneWidget);
    expect(upNext, findsNothing);
    expect(onHome(strings.homeNewGetStarted), findsNothing);

    await tester.tap(buttonNamed(strings.eventsStartEvent));
    await tester.pumpAndSettle();
    expect(routerPath(tester), AppRoutes.newEvent);
  });

  testWidgets('the "+" opens the New event sheet, whose Set a date opens '
      'Create event (Sprint 7)', (tester) async {
    await friendsgiving().pump(tester);
    await tester.tap(
      find.descendant(
        of: find.byType(AppTopBar),
        matching: find.byWidgetPredicate(
          (widget) => widget is AppIconButton && widget.icon == AppIcons.plus,
        ),
      ),
    );
    await tester.pumpAndSettle();
    expect(find.text(strings.newEventSheetTitle), findsOneWidget);
    await tester.tap(find.text(strings.newEventSheetSetADate));
    await tester.pumpAndSettle();
    expect(routerPath(tester), AppRoutes.newEvent);
  });

  testWidgets('a new group: the first event made on another phone shows '
      'after a pull down, and the steps leave', (tester) async {
    final world = EventsWorld.of(sam, [sam, jordan]);
    await world.pump(tester);
    expect(onHome(strings.homeNewGetStarted), findsOneWidget);

    world.add('Friendsgiving', central(saturday, 17), host: jordan);
    await pullDown(tester, onHome(strings.homeNewGetStarted));

    expect(onHome(strings.homeNewGetStarted), findsNothing);
    expect(onHome('Friendsgiving'), findsOneWidget);
    expect(upNextChip(tester).label, strings.eventChipReply);
  });

  testWidgets('a pull down picks up a sooner event in Up next\'s place', (
    tester,
  ) async {
    final world = friendsgiving();
    await world.pump(tester);
    world.add('Breakfast', central(saturday, 13));
    await pullDown(tester, upNext);
    expect(inUpNext('Breakfast'), findsOneWidget);
    expect(inUpNext('Friendsgiving'), findsNothing);
  });

  testWidgets('a failed pull down keeps Up next and says so', (tester) async {
    final world = friendsgiving();
    await world.pump(tester);
    world.events.upcomingError = const EventsFailure(EventsProblem.unreachable);
    await pullDown(tester, upNext);
    expect(upNext, findsOneWidget);
    expect(find.text(strings.refreshFailed), findsOneWidget);
  });

  testWidgets('a failed first load of the events shows MvpHomeError\'s '
      'words, and Try again loads Up next', (tester) async {
    final world = friendsgiving();
    world.events.hasAnyError = const EventsFailure(EventsProblem.unreachable);
    await world.pump(tester);

    expect(onHome(strings.homeLoadFailedTitle), findsOneWidget);
    expect(strings.homeLoadFailedTitle, 'Couldn’t load your plans');
    expect(onHome(strings.homeLoadFailedMessage), findsOneWidget);

    world.events.hasAnyError = null;
    await tester.tap(onHome(strings.errorStateTryAgain));
    await tester.pumpAndSettle();
    expect(upNext, findsOneWidget);
  });

  testWidgets('while it isn\'t known whether the group has events, the '
      'skeleton is the Up next card\'s (MvpHomeLoading), heard as Loading '
      'your plans', (tester) async {
    final semantics = tester.ensureSemantics();
    final world = friendsgiving();
    world.events.hold = Completer<void>();
    await world.pump(tester, settle: false);
    await tester.pump();
    await tester.pump(LoadingTiming.quietFor);

    expect(find.byType(UpNextSkeleton), findsOneWidget);
    expect(find.byType(HomeSkeleton), findsNothing);
    expect(find.bySemanticsLabel(strings.homeLoadingLabel), findsOneWidget);

    world.events.hold!.complete();
    await tester.pumpAndSettle();
    expect(find.byType(UpNextSkeleton), findsNothing);
    expect(upNext, findsOneWidget);
    semantics.dispose();
  });

  testWidgets('a group known to have no event yet gets the new group\'s '
      'skeleton', (tester) async {
    final world = EventsWorld.of(sam, [sam, jordan]);
    world.crew.groupHold = Completer<void>();
    await world.pump(tester, settle: false);
    await tester.pump();
    await tester.pump(LoadingTiming.quietFor);
    expect(find.byType(HomeSkeleton), findsOneWidget);
    expect(find.byType(UpNextSkeleton), findsNothing);
    world.crew.groupHold!.complete();
    await tester.pumpAndSettle();
  });

  // The Up next skeleton holds the tallest card that can land with a title
  // and a place of one line each: the widest tile, UP NEXT, and who is
  // going in each shape beside or over each chip. Checked with nobody
  // going and with one, three and four friends, each with each answer.
  for (final phone in [smallestPhone, everydayPhone, largestPhone]) {
    for (final scale in phoneTextScales) {
      testWidgets('the Up next skeleton is as tall as any card that lands '
          'with one-line words, at the same place: on the ${phone.name} at '
          '${scale}x text', (tester) async {
        final people = [sam, jordan, alex, riley, testPeople[4]];
        for (final going in [0, 1, 3, 4]) {
          for (final answer in [null, ...RsvpResponse.values]) {
            await tester.pumpWidget(const SizedBox.shrink());
            final world = EventsWorld.of(sam, people);
            world.add(
              'Pie',
              central(december(9), 18),
              answers: {
                for (final p in people.skip(1).take(going))
                  p: RsvpResponse.going,
                sam: ?answer,
              },
            );
            world.events.hold = Completer<void>();
            await world.pump(
              tester,
              phone: phone,
              textScale: scale,
              settle: false,
            );
            await tester.pump();
            await tester.pump(LoadingTiming.quietFor);
            final held = tester.getRect(
              find.descendant(
                of: find.byType(UpNextSkeleton),
                matching: find.byType(AppCard),
              ),
            );
            world.events.hold!.complete();
            await tester.pumpAndSettle();
            final landed = tester.getRect(upNext);
            final which = '$going going, Sam ${answer?.name ?? 'unanswered'}';
            expect(landed.topLeft, held.topLeft, reason: which);
            expect(landed.width, held.width, reason: which);
            expect(
              landed.height,
              lessThanOrEqualTo(held.height + 0.01),
              reason: which,
            );
          }
        }
      });
    }
  }
}
