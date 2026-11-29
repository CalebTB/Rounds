// Motion 14 · Card to event page: an event card on the Events tab or Home
// grows into its page, with the words fading rather than stretching and
// the screen behind sinking back; Back shrinks the page into its card.
// With Reduce Motion on it is the fast crossfade.
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:rounds/core/theme/theme.dart';
import 'package:rounds/core/widgets/motion/card_open_route.dart';
import 'package:rounds/core/widgets/widgets.dart';
import 'package:rounds/features/event/event_screen.dart';
import 'package:rounds/features/events/event_card.dart';
import 'package:rounds/features/events/events_providers.dart';
import 'package:rounds/features/events/events_screen.dart';
import 'package:rounds/features/events/rsvp_response.dart';
import 'package:rounds/features/home/home_screen.dart';
import 'package:rounds/features/home/up_next_card.dart';

import '../../support/app_harness.dart';
import '../../support/real_font.dart';
import '../home/home_support.dart';
import 'events_support.dart';

EventsWorld world() => EventsWorld.of(sam, [sam, jordan])
  ..add(
    'Friendsgiving',
    central(saturday, 17),
    place: 'Jordan’s place',
    answers: {sam: RsvpResponse.going},
  )
  ..add('Pizza + Mario Kart', central(december(3), 19));

final page = find.byType(EventScreen);

/// The navigator the page is on.
RenderBox navigatorOf(WidgetTester tester) => tester.renderObject<RenderBox>(
  find.ancestor(of: page, matching: find.byType(Navigator)).first,
);

/// Whether [finder] is drawn without any scale between it and [tester]'s
/// page's navigator: moved, perhaps, but never stretched.
void expectUnscaled(WidgetTester tester, Finder finder) {
  final box = tester.renderObject<RenderBox>(finder);
  final matrix = box.getTransformTo(navigatorOf(tester));
  expect(matrix.getMaxScaleOnAxis(), closeTo(1, 0.0001));
}

/// How far the screen under the page is scaled.
double sinkOf(WidgetTester tester, Type screen) {
  // Under an opaque page that has come in, the screen is offstage.
  final scales = tester.widgetList<ScaleTransition>(
    find.ancestor(
      of: find.byType(screen, skipOffstage: false),
      matching: find.byType(ScaleTransition),
    ),
  );
  return scales.fold(1.0, (scale, t) => scale * t.scale.value);
}

/// The box the page grows in.
Finder boxOf() =>
    find.ancestor(of: page, matching: find.byType(ClipRRect)).first;

/// The chips drawn in the box but not on the page: the card's copy.
List<String> copyChips(WidgetTester tester) {
  final inBox = find.descendant(of: boxOf(), matching: find.byType(AppChip));
  final onPage = find.descendant(of: page, matching: find.byType(AppChip));
  final pageChips = onPage.evaluate().toSet();
  return [
    for (final element in inBox.evaluate())
      if (!pageChips.contains(element)) (element.widget as AppChip).label,
  ];
}

/// Whether the card with [title] is shown in its place.
bool cardShown(WidgetTester tester, String title) => tester
    .widget<Visibility>(
      find.ancestor(of: cardOf(title), matching: find.byType(Visibility)).first,
    )
    .visible;

/// Runs [length] of motion in frames, as a phone does, rather than in one
/// jump: the screen behind catches up a frame after Back starts.
Future<void> frames(WidgetTester tester, Duration length) async {
  const frame = Duration(milliseconds: 16);
  for (var run = Duration.zero; run < length; run += frame) {
    await tester.pump(frame);
  }
}

Future<void> tapBack(WidgetTester tester, String tab) async {
  await tester.tap(
    find.descendant(of: find.byType(AppTopBar), matching: find.text(tab)).last,
  );
  await tester.pump();
}

void main() {
  setUpAll(loadRoboto);

  testWidgets('the card hides only once the box is drawn over it: no frame '
      'shows neither', (tester) async {
    await world().openEvents(tester);
    await tester.tap(cardOf('Friendsgiving'));
    await tester.pump(); // laid out offstage, for heroes
    expect(cardShown(tester, 'Friendsgiving'), isTrue);
    await tester.pump(); // the box's first frame on screen
    expect(boxOf(), findsOneWidget);
    expect(cardShown(tester, 'Friendsgiving'), isTrue);
    await tester.pump();
    expect(cardShown(tester, 'Friendsgiving'), isFalse);
    await tester.pumpAndSettle();
  });

  testWidgets('Back shrinks into the card as it is now: answered Going on '
      'the page, the card it shrinks into says Going', (tester) async {
    final w = world()..add('Holiday party', central(december(12), 20));
    await w.openEvents(tester);
    await tester.tap(cardOf('Holiday party'));
    await tester.pump();
    await tester.pump();
    expect(copyChips(tester), [strings.eventChipReply]);
    await tester.pumpAndSettle();

    await tester.tap(
      find.descendant(of: page, matching: find.text(strings.eventRsvpGoing)),
    );
    await tester.pumpAndSettle();

    await tapBack(tester, strings.tabEvents);
    await frames(tester, AppDurations.durationBase ~/ 4);
    expect(copyChips(tester), [strings.eventChipGoing]);
    await tester.pumpAndSettle();
    final chip = tester.widget<AppChip>(
      find.descendant(
        of: cardOf('Holiday party'),
        matching: find.byType(AppChip),
      ),
    );
    expect(chip.label, strings.eventChipGoing);
  });

  testWidgets('after the list moves while the page is up, Back lands on the '
      'event\'s own card, where it is now', (tester) async {
    final w = world();
    await w.openEvents(tester);
    final before = tester.getRect(cardOf('Pizza + Mario Kart'));
    await tester.tap(cardOf('Pizza + Mario Kart'));
    await tester.pumpAndSettle();

    // A sooner December event comes in above it.
    w.add('Brunch', central(december(1), 11));
    ProviderScope.containerOf(
      tester.element(find.byType(EventsScreen, skipOffstage: false)),
    ).invalidate(upcomingEventsProvider(w.groupId));
    await tester.pumpAndSettle();

    await tapBack(tester, strings.tabEvents);
    await frames(
      tester,
      AppDurations.durationBase - const Duration(milliseconds: 40),
    );
    final box = tester.getRect(boxOf());
    await tester.pumpAndSettle();
    final after = tester.getRect(cardOf('Pizza + Mario Kart'));
    expect(after.top, greaterThan(before.top + 1));
    expect((box.top - after.top).abs(), lessThan(4));
    expect(cardShown(tester, 'Pizza + Mario Kart'), isTrue);
    expect(cardShown(tester, 'Brunch'), isTrue);
  });

  testWidgets('when its card has gone from the list, Back fades the page '
      'out where it is', (tester) async {
    final w = world();
    await w.openEvents(tester);
    await tester.tap(cardOf('Pizza + Mario Kart'));
    await tester.pumpAndSettle();

    // The day passes: every event is over.
    w.clock.current = w.clock.current.add(const Duration(days: 6));
    ProviderScope.containerOf(
      tester.element(find.byType(EventsScreen, skipOffstage: false)),
    ).invalidate(upcomingEventsProvider(w.groupId));
    await tester.pumpAndSettle();

    await tapBack(tester, strings.tabEvents);
    await frames(tester, AppDurations.durationFast ~/ 2);
    expect(tester.getRect(boxOf()), Offset.zero & navigatorOf(tester).size);
    expect(copyChips(tester), isEmpty);
    final fade = tester.widget<FadeTransition>(
      find.ancestor(of: page, matching: find.byType(FadeTransition)).first,
    );
    expect(fade.opacity.value, lessThan(1));
    await tester.pumpAndSettle();
    expect(page, findsNothing);
    expect(onEvents(strings.eventsEmptyTitle), findsOneWidget);
  });

  testWidgets('on Home, when a sooner event takes Up next\'s place while the '
      'page is up, Back fades it out', (tester) async {
    final w = world();
    await w.pump(tester);
    await tester.tap(find.byType(UpNextCard));
    await tester.pumpAndSettle();
    w.add('Breakfast', central(saturday, 13));
    ProviderScope.containerOf(
      tester.element(find.byType(HomeScreen, skipOffstage: false)),
    ).invalidate(upcomingEventsProvider(w.groupId));
    await tester.pumpAndSettle();

    await tapBack(tester, strings.tabHome);
    await frames(tester, AppDurations.durationFast ~/ 2);
    expect(tester.getRect(boxOf()), Offset.zero & navigatorOf(tester).size);
    await tester.pumpAndSettle();
    expect(find.text('Breakfast'), findsWidgets);
  });

  group('swiping back from the left edge on iPhone', () {
    final iPhone = TargetPlatformVariant.only(TargetPlatform.iOS);

    /// Drags in from the left edge [by] points, in frames, and holds.
    Future<TestGesture> swipe(WidgetTester tester, {double by = 250}) async {
      final finger = await tester.startGesture(const Offset(5, 400));
      const step = 25.0;
      for (var moved = 0.0; moved < by; moved += step) {
        await finger.moveBy(const Offset(step, 0));
        await tester.pump(const Duration(milliseconds: 16));
      }
      return finger;
    }

    testWidgets(
      'mid-swipe the box shows the card as it is now: Going, '
      'answered on the page',
      variant: iPhone,
      (tester) async {
        final w = world()..add('Holiday party', central(december(12), 20));
        await w.openEvents(tester);
        await tester.tap(cardOf('Holiday party'));
        await tester.pumpAndSettle();
        await tester.tap(
          find.descendant(
            of: page,
            matching: find.text(strings.eventRsvpGoing),
          ),
        );
        await tester.pumpAndSettle();

        final finger = await swipe(tester);
        expect(copyChips(tester), [strings.eventChipGoing]);
        await finger.up();
        await tester.pumpAndSettle();
        expect(page, findsNothing);
      },
    );

    testWidgets(
      'mid-swipe the box heads for where the card is now, after '
      'the list moved',
      variant: iPhone,
      (tester) async {
        final w = world();
        await w.openEvents(tester);
        final before = tester.getRect(cardOf('Pizza + Mario Kart'));
        await tester.tap(cardOf('Pizza + Mario Kart'));
        await tester.pumpAndSettle();
        w.add('Brunch', central(december(1), 11));
        ProviderScope.containerOf(
          tester.element(find.byType(EventsScreen, skipOffstage: false)),
        ).invalidate(upcomingEventsProvider(w.groupId));
        await tester.pumpAndSettle();

        final finger = await swipe(tester);
        final route = ModalRoute.of(tester.element(page))!;
        final open = route.animation!.value;
        final box = tester.getRect(boxOf());
        final whole = Offset.zero & navigatorOf(tester).size;
        await finger.up();
        await tester.pumpAndSettle();
        final after = tester.getRect(cardOf('Pizza + Mario Kart'));
        expect(after.top, greaterThan(before.top + 1));
        expect(cardShown(tester, 'Pizza + Mario Kart'), isTrue);
        // Mid-swipe the box was the card's place now, grown as far as the
        // finger had left it, not the place it opened from.
        final heading = Rect.lerp(after, whole, open)!;
        final stale = Rect.lerp(before, whole, open)!;
        expect((box.top - heading.top).abs(), lessThan(2));
        expect((box.top - stale.top).abs(), greaterThan(2));
      },
    );

    testWidgets(
      'mid-swipe, with the card gone from the list, the page fades '
      'where it is',
      variant: iPhone,
      (tester) async {
        final w = world();
        await w.openEvents(tester);
        await tester.tap(cardOf('Pizza + Mario Kart'));
        await tester.pumpAndSettle();
        w.clock.current = w.clock.current.add(const Duration(days: 6));
        ProviderScope.containerOf(
          tester.element(find.byType(EventsScreen, skipOffstage: false)),
        ).invalidate(upcomingEventsProvider(w.groupId));
        await tester.pumpAndSettle();

        final finger = await swipe(tester);
        expect(tester.getRect(boxOf()), Offset.zero & navigatorOf(tester).size);
        expect(copyChips(tester), isEmpty);
        await finger.up();
        await tester.pumpAndSettle();
        expect(page, findsNothing);
      },
    );
  });

  testWidgets('Home\'s box starts from Up next\'s own corners, radius-lg', (
    tester,
  ) async {
    await world().pump(tester);
    await tester.tap(find.byType(UpNextCard));
    await tester.pump();
    await tester.pump();
    final clip = tester.widget<ClipRRect>(boxOf());
    final corner = (clip.borderRadius as BorderRadius).topLeft.x;
    expect(corner, greaterThan(AppRadii.radiusMd));
    expect(corner, lessThanOrEqualTo(AppRadii.radiusLg));
    await tester.pumpAndSettle();
  });

  testWidgets('an Events card grows into its page: the box from the card to '
      'the screen on Glide, the words fading at full size, the list '
      'sinking back; Back shrinks it home', (tester) async {
    await world().openEvents(tester);
    final card = cardOf('Friendsgiving');
    final start = tester.getRect(card);

    await tester.tap(card);
    // The push's first frame is laid out offstage, for heroes.
    await tester.pump();
    await tester.pump();
    expect(page, findsOneWidget);
    expect(
      tester.widget<EventScreen>(page).opening,
      isTrue,
      reason: 'the page plays its part: title and details rise in',
    );

    // Half way through `durationBase`: the box is between the card and the
    // screen, the page is laid out whole and never scaled, the card on the
    // list is hidden, and the list is sinking.
    await tester.pump(AppDurations.durationBase ~/ 2);
    final route = ModalRoute.of(tester.element(page))!;
    expect(route, isA<CardOpenRoute<void>>());
    final navigator = navigatorOf(tester);
    final box = tester.getRect(
      find
          .descendant(of: find.byType(Stack), matching: find.byType(ClipRRect))
          .first,
    );
    expect(box.width, greaterThan(start.width));
    expect(box.width, lessThan(navigator.size.width + 0.01));
    expect(box.top, lessThan(start.top));
    expect(tester.getSize(page), navigator.size);
    expectUnscaled(tester, page);
    for (final words in tester.widgetList<Text>(
      find.descendant(of: page, matching: find.byType(Text)),
    )) {
      expectUnscaled(tester, find.byWidget(words).first);
    }
    final hidden = tester.widget<Visibility>(
      find.ancestor(of: card, matching: find.byType(Visibility)).first,
    );
    expect(hidden.visible, isFalse);
    final sink = sinkOf(tester, EventsScreen);
    expect(sink, lessThan(1));
    expect(sink, greaterThan(MotionAmounts.cardOpenSinkScale));

    await tester.pumpAndSettle();
    expect(tester.getRect(page), Offset.zero & navigator.size);
    // Its back names the tab it opened in, and the tab bar stays.
    expect(
      find.descendant(of: page, matching: find.text(strings.tabEvents)),
      findsOneWidget,
    );
    expect(find.byType(AppTabBar).hitTestable(), findsOneWidget);

    // Back: the page shrinks into its card, which shows again in its place.
    final back = find.descendant(
      of: find.byType(AppTopBar),
      matching: find.text(strings.tabEvents),
    );
    await tester.tap(back.last);
    await tester.pump();
    await tester.pump(AppDurations.durationBase ~/ 2);
    expect(page, findsOneWidget);
    // The list is coming back up from behind it.
    final rising = sinkOf(tester, EventsScreen);
    expect(rising, lessThan(1));
    expect(rising, greaterThan(MotionAmounts.cardOpenSinkScale));
    await tester.pumpAndSettle();
    expect(page, findsNothing);
    expect(tester.getRect(card), start);
    expect(
      tester
          .widget<Visibility>(
            find.ancestor(of: card, matching: find.byType(Visibility)).first,
          )
          .visible,
      isTrue,
    );
    expect(sinkOf(tester, EventsScreen), 1);
  });

  testWidgets('Home\'s Up next grows into its page too, its back reading '
      'Home', (tester) async {
    await world().pump(tester);
    await tester.tap(find.byType(UpNextCard));
    await tester.pump();
    await tester.pump();
    await tester.pump(AppDurations.durationBase ~/ 2);
    expect(sinkOf(tester, HomeScreen), lessThan(1));
    await tester.pumpAndSettle();
    expect(page, findsOneWidget);
    expect(ModalRoute.of(tester.element(page)), isA<CardOpenRoute<void>>());
    expect(
      find.descendant(of: page, matching: find.text(strings.tabHome)),
      findsOneWidget,
    );
  });

  for (final (tab, open) in [
    (
      'Events',
      (WidgetTester tester) async {
        await world().openEvents(tester);
        await tester.tap(cardOf('Pizza + Mario Kart'));
      },
    ),
    (
      'Home',
      (WidgetTester tester) async {
        await world().pump(tester);
        await tester.tap(find.byType(UpNextCard));
      },
    ),
  ]) {
    testWidgets('tapping $tab in the tab bar again closes a page a card '
        'opened, back to the tab\'s root', (tester) async {
      await open(tester);
      await tester.pumpAndSettle();
      expect(page, findsOneWidget);
      await tester.tap(
        tabBarLabel(tab == 'Events' ? strings.tabEvents : strings.tabHome),
      );
      await tester.pumpAndSettle();
      expect(page, findsNothing);
      expect(
        find.byType(tab == 'Events' ? EventsScreen : HomeScreen).hitTestable(),
        findsOneWidget,
      );
    });
  }

  testWidgets('the phone\'s own back closes it', (tester) async {
    await world().openEvents(tester);
    await tester.tap(cardOf('Pizza + Mario Kart'));
    await tester.pumpAndSettle();
    expect(page, findsOneWidget);
    await tester.binding.handlePopRoute();
    await tester.pumpAndSettle();
    expect(page, findsNothing);
    expect(find.byType(EventCard).hitTestable(), findsWidgets);
  });

  testWidgets('with Reduce Motion the page comes in through the crossfade: '
      'nothing grows, sinks or hides', (tester) async {
    tester.platformDispatcher.accessibilityFeaturesTestValue =
        const FakeAccessibilityFeatures(disableAnimations: true);
    addTearDown(tester.platformDispatcher.clearAccessibilityFeaturesTestValue);
    await world().openEvents(tester);
    final card = cardOf('Friendsgiving');
    await tester.tap(card);
    await tester.pump();
    await tester.pump();

    // The page fills the screen from the start, unscaled; no box grows
    // from the card. It fades in over `durationFast`.
    expect(tester.getRect(page), Offset.zero & navigatorOf(tester).size);
    expect(tester.getRect(boxOf()), Offset.zero & navigatorOf(tester).size);
    expectUnscaled(tester, page);
    await tester.pump(AppDurations.durationFast ~/ 2);
    final fade = tester.widget<FadeTransition>(
      find.ancestor(of: page, matching: find.byType(FadeTransition)).first,
    );
    expect(fade.opacity.value, greaterThan(0));
    expect(fade.opacity.value, lessThan(1));
    expect(sinkOf(tester, EventsScreen), 1);
    expect(
      tester
          .widget<Visibility>(
            find.ancestor(of: card, matching: find.byType(Visibility)).first,
          )
          .visible,
      isTrue,
    );
    await tester.pumpAndSettle();
    expect(page, findsOneWidget);
    expect(sinkOf(tester, EventsScreen), 1);
  });
}
