// The Secret Santa card on the event page (MvpSantaEvent) and the Secret
// Santa screen in its friend states: before you answer (MvpSanta), signed
// up with the wish list (MvpSantaIn, MvpSantaInEdit), drawn (MvpSantaMatch,
// MvpSantaRevealed) and not in the draw; the host's screen with setup
// above the same sections; and loading, couldn't load, not found and off.
// Done-when: "The match hides again every time you leave the screen."
//
// The match card wiggles until it has been revealed, so a drawn screen
// never settles: those tests step frames instead.
import 'dart:async';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:rounds/core/auth/stand_in/test_people.dart';
import 'package:rounds/core/theme/theme.dart';
import 'package:rounds/core/widgets/choice/choice_tick_label.dart';
import 'package:rounds/core/widgets/top_bar/top_bar_back.dart';
import 'package:rounds/core/widgets/widgets.dart';
import 'package:rounds/features/event/event_screen.dart';
import 'package:rounds/features/event/santa_event_card.dart';
import 'package:rounds/features/santa/data/santa_failure.dart';
import 'package:rounds/features/santa/host/santa_draw_stage.dart';
import 'package:rounds/features/santa/host/santa_host_setup.dart';
import 'package:rounds/features/santa/models/santa_answer.dart';
import 'package:rounds/features/santa/models/wish_list.dart';
import 'package:rounds/features/santa/screen/santa_screen.dart';
import 'package:rounds/features/santa/screen/santa_not_in_draw.dart';
import 'package:rounds/features/santa/screen/santa_skeleton.dart';
import 'package:rounds/features/santa/screen/santa_whos_in.dart';
import 'package:rounds/features/santa/screen/santa_wish_screen.dart';
import 'package:rounds/features/santa/state/santa_providers.dart';
import 'package:rounds/features/santa/widgets/match_card.dart';

import '../../../support/app_harness.dart';
import '../../event/event_test_kit.dart' show EventWorld, openEvent, onEvent;
import 'santa_screen_kit.dart';

/// Lets motion run for a while without waiting for the match card's
/// wiggle, which never settles.
Future<void> step(WidgetTester tester) async {
  for (var i = 0; i < 30; i++) {
    await tester.pump(const Duration(milliseconds: 50));
  }
}

Finder get noteField =>
    onSanta(find.widgetWithText(AppTextField, strings.santaWishNoteLabel));

Finder editable(Finder field) =>
    find.descendant(of: field, matching: find.byType(EditableText));

Future<void> pick(WidgetTester tester, String label) async {
  await tester.tap(
    find.descendant(
      of: onSanta(find.byType(AppChoice<SantaAnswer>)),
      matching: find.text(label),
    ),
  );
  await tester.pumpAndSettle();
}

void main() {
  group('the card on the event page', () {
    testWidgets('shows Secret Santa, Are you in? and the summary, and opens '
        'the screen with back naming the event', (tester) async {
      final world = SantaWorld(alex)
        ..santa.budgetCents = 3000
        ..answers({
          for (final p in [sam, jordan, riley, casey, morgan, taylor])
            p: SantaAnswer.joined,
        });
      await world.pump(tester);
      await openEvent(tester, world.eventId);

      final card = onEvent(find.byType(SantaEventCard));
      expect(card, findsOneWidget);
      expect(
        find.descendant(of: card, matching: find.text(strings.eventSantaTitle)),
        findsOneWidget,
      );
      expect(
        find.descendant(of: card, matching: find.text(strings.eventSantaAsk)),
        findsOneWidget,
      );
      expect(
        find.descendant(
          of: card,
          matching: find.text('\$30 limit · 6 in · names not drawn yet'),
        ),
        findsOneWidget,
      );

      await tester.ensureVisible(card);
      await tester.tap(card);
      await tester.pumpAndSettle();
      expect(find.byType(SantaScreen), findsOneWidget);
      expect(
        find.descendant(
          of: onSanta(find.byType(TopBarBack)),
          matching: find.text('Secret Santa swap'),
        ),
        findsOneWidget,
      );

      // Back goes to the event page.
      await tester.tap(onSanta(find.byType(TopBarBack)));
      await tester.pumpAndSettle();
      expect(find.byType(SantaScreen), findsNothing);
      expect(find.byType(EventScreen), findsOneWidget);
    });

    testWidgets('says where you stand once you answer and once names are '
        'drawn', (tester) async {
      final world = SantaWorld(alex)..answers({alex: SantaAnswer.joined});
      await world.pump(tester);
      await openEvent(tester, world.eventId);
      final card = onEvent(find.byType(SantaEventCard));
      expect(
        find.descendant(
          of: card,
          matching: find.text(strings.eventSantaYoureIn),
        ),
        findsOneWidget,
      );
      expect(
        find.descendant(
          of: card,
          matching: find.text(strings.eventSantaSummaryOpen(1)),
        ),
        findsOneWidget,
      );
    });

    testWidgets('isn\'t on an event with Secret Santa off', (tester) async {
      final world = EventWorld(alex);
      final id = world.friendsgiving();
      await world.pump(tester);
      await openEvent(tester, id);
      expect(find.byType(SantaEventCard), findsNothing);
    });
  });

  group('before the draw', () {
    testWidgets('before you answer: the limit and day, the host named, '
        'nothing picked, and who\'s in so far (MvpSanta)', (tester) async {
      final world = SantaWorld(jordan)
        ..santa.budgetCents = 3000
        ..answers({
          for (final p in [sam, riley, casey, morgan, taylor])
            p: SantaAnswer.joined,
        });
      await world.pump(tester);
      await world.open(tester);

      expect(onSanta(find.text(strings.santaTitle)), findsOneWidget);
      expect(
        onSanta(find.text('\$30 limit · swap on Sat, Dec 19')),
        findsOneWidget,
      );
      expect(
        onSanta(find.text(strings.santaAskExplainer('Sam'))),
        findsOneWidget,
      );
      final choice = tester.widget<AppChoice<SantaAnswer>>(
        onSanta(find.byType(AppChoice<SantaAnswer>)),
      );
      expect(choice.picked, isNull);
      expect(onSanta(find.text(strings.santaInSoFar(5))), findsOneWidget);
      expect(
        onSanta(find.text('You and Alex haven’t answered.')),
        findsOneWidget,
      );
      expect(
        onSanta(find.text(strings.santaYourWishList.toUpperCase())),
        findsNothing,
      );
      expect(find.byType(SantaHostSetup), findsNothing);
    });

    testWidgets('with no limit the line is the day alone', (tester) async {
      final world = SantaWorld(jordan);
      await world.pump(tester);
      await world.open(tester);
      expect(onSanta(find.text('Swap on Sat, Dec 19')), findsOneWidget);
      expect(onSanta(find.text(strings.santaInSoFar(0))), findsOneWidget);
    });

    testWidgets('who hasn\'t answered: one friend, two, and more', (
      tester,
    ) async {
      final world = SantaWorld(jordan)
        ..answers({
          for (final p in [sam, jordan, riley, casey, morgan, taylor])
            p: SantaAnswer.joined,
        });
      await world.pump(tester);
      await world.open(tester);
      expect(onSanta(find.text('Alex hasn’t answered.')), findsOneWidget);
    });

    testWidgets('more than two others are counted', (tester) async {
      final world = SantaWorld(jordan)..answers({jordan: SantaAnswer.joined});
      await world.pump(tester);
      await world.open(tester);
      expect(
        onSanta(find.text(strings.santaWaitingMore('Sam', 5))),
        findsOneWidget,
      );
    });

    testWidgets('I\'m in saves and shows your wish list; Not this year hides '
        'it again', (tester) async {
      final world = SantaWorld(jordan);
      await world.pump(tester);
      await world.open(tester);

      await pick(tester, strings.santaAnswerIn);
      expect(world.santa.answers[jordan.id], SantaAnswer.joined);
      expect(
        onSanta(find.text(strings.santaYourWishList.toUpperCase())),
        findsOneWidget,
      );
      expect(noteField, findsOneWidget);
      expect(onSanta(find.text(strings.santaAddLinkTile)), findsOneWidget);
      expect(onSanta(find.text(strings.santaInSoFar(1))), findsOneWidget);

      await pick(tester, strings.santaAnswerOut);
      expect(world.santa.answers[jordan.id], SantaAnswer.notThisYear);
      expect(noteField, findsNothing);
    });

    testWidgets('your answer has a check before its words (MvpSantaIn)', (
      tester,
    ) async {
      final world = SantaWorld(jordan);
      await world.pump(tester);
      await world.open(tester);
      Finder checkBy(String words) => onSanta(
        find.descendant(
          of: find.ancestor(
            of: find.text(words),
            matching: find.byType(ChoiceTickLabel),
          ),
          matching: find.byType(AppIcon),
        ),
      );
      expect(checkBy(strings.santaAnswerIn), findsNothing);
      expect(checkBy(strings.santaAnswerOut), findsNothing);

      await pick(tester, strings.santaAnswerIn);
      expect(checkBy(strings.santaAnswerIn), findsOneWidget);
      expect(checkBy(strings.santaAnswerOut), findsNothing);

      await pick(tester, strings.santaAnswerOut);
      expect(checkBy(strings.santaAnswerIn), findsNothing);
      expect(checkBy(strings.santaAnswerOut), findsOneWidget);
    });

    testWidgets('an answer that doesn\'t save goes back and says so', (
      tester,
    ) async {
      final world = SantaWorld(jordan);
      world.santa.answerFailure = const SantaFailure(SantaProblem.unreachable);
      await world.pump(tester);
      await world.open(tester);
      await pick(tester, strings.santaAnswerIn);
      final choice = tester.widget<AppChoice<SantaAnswer>>(
        onSanta(find.byType(AppChoice<SantaAnswer>)),
      );
      expect(choice.picked, isNull);
      expect(find.text(strings.santaAnswerFailed), findsOneWidget);
    });

    testWidgets('an answer that comes after the draw moves on to it, with no '
        'connection problem', (tester) async {
      final world = SantaWorld(jordan);
      await world.pump(tester);
      await world.open(tester);
      // The host draws while Jordan is deciding.
      world.santa.drawnAt = DateTime.utc(2026, 12, 10, 20);
      await tester.tap(
        find.descendant(
          of: onSanta(find.byType(AppChoice<SantaAnswer>)),
          matching: find.text(strings.santaAnswerIn),
        ),
      );
      // Short of the confirm toast's own time, which a settle would outrun.
      await tester.pump();
      await tester.pump(AppDurations.durationBase * 2);

      expect(find.text(strings.santaAnswerFailed), findsNothing);
      expect(find.text(strings.toastRetry), findsNothing);
      expect(find.text(strings.santaAnswerJustDrawn), findsOneWidget);
      expect(onSanta(find.byType(SantaNotInDraw)), findsOneWidget);
      expect(world.santa.answers, isNot(contains(jordan.id)));
    });

    testWidgets('the host sees setup, then Are you in? and the wish list, '
        'and no who\'s in row of the friends\'', (tester) async {
      final world = SantaWorld(sam)..answers({sam: SantaAnswer.joined});
      await world.pump(tester);
      await world.open(tester);
      expect(find.byType(SantaHostSetup), findsOneWidget);
      expect(onSanta(find.text(strings.santaAskExplainerYou)), findsOneWidget);
      expect(find.byType(SantaWhosIn), findsNothing);
      expect(noteField, findsOneWidget);
      final setup = tester.getTopLeft(find.byType(SantaHostSetup));
      final ask = tester.getTopLeft(onSanta(find.text(strings.santaAskTitle)));
      expect(setup.dy, lessThan(ask.dy));
    });
  });

  group('the wish list', () {
    Future<SantaWorld> signedUp(WidgetTester tester, {WishList? wish}) async {
      final world = SantaWorld(jordan)..answers({jordan: SantaAnswer.joined});
      if (wish != null) world.santa.wishes[jordan.id] = wish;
      await world.pump(tester);
      await world.open(tester);
      return world;
    }

    testWidgets('the note saves after a pause, not on each key', (
      tester,
    ) async {
      final world = await signedUp(tester);
      await tester.enterText(editable(noteField), 'W');
      await tester.enterText(editable(noteField), 'Wo');
      await tester.pump(WishTiming.saveAfter ~/ 2);
      expect(world.santa.wishesSaved, isEmpty);
      await tester.pump(WishTiming.saveAfter);
      await tester.pumpAndSettle();
      expect(world.santa.wishesSaved, [const WishList(note: 'Wo')]);
    });

    testWidgets('leaving the note saves it at once', (tester) async {
      final world = await signedUp(tester);
      await tester.enterText(editable(noteField), 'Wool socks');
      FocusManager.instance.primaryFocus?.unfocus();
      await tester.pump();
      expect(world.santa.wishesSaved, [const WishList(note: 'Wool socks')]);
      await tester.pumpAndSettle();
    });

    testWidgets('a link pasted into the note moves into a tile', (
      tester,
    ) async {
      final world = await signedUp(tester);
      await tester.enterText(editable(noteField), 'Wool socks');
      await tester.enterText(
        editable(noteField),
        'Wool socks https://www.example.com/shop/grill',
      );
      await tester.pumpAndSettle();
      expect(
        tester.widget<EditableText>(editable(noteField)).controller.text,
        'Wool socks',
      );
      final tile = onSanta(find.byType(AppLinkTile));
      expect(tile, findsOneWidget);
      expect(
        find.descendant(of: tile, matching: find.text('example.com')),
        findsOneWidget,
      );
      await tester.pump(WishTiming.saveAfter);
      await tester.pumpAndSettle();
      expect(
        world.santa.wishesSaved.last,
        const WishList(
          note: 'Wool socks',
          links: [WishLink(url: 'https://www.example.com/shop/grill')],
        ),
      );
    });

    testWidgets('a link typed a key at a time stays in the note', (
      tester,
    ) async {
      await signedUp(tester);
      const typed = 'https://ex.co';
      for (var i = 1; i <= typed.length; i++) {
        await tester.enterText(editable(noteField), typed.substring(0, i));
      }
      await tester.pumpAndSettle();
      expect(onSanta(find.byType(AppLinkTile)), findsNothing);
      expect(
        tester.widget<EditableText>(editable(noteField)).controller.text,
        typed,
      );
    });

    testWidgets('Add a link takes the link and a name, and the tile shows '
        'both (MvpSantaInEdit)', (tester) async {
      final world = await signedUp(tester);
      await tester.tap(onSanta(find.text(strings.santaAddLinkTile)));
      await tester.pumpAndSettle();
      expect(find.text(strings.santaAddLinkSubtitle), findsOneWidget);

      final link = find.widgetWithText(AppTextField, strings.santaLinkLabel);
      final name = find.widgetWithText(
        AppTextField,
        strings.santaLinkNameLabel,
      );
      await tester.enterText(editable(link), 'not a link');
      await tester.tap(
        find.widgetWithText(AppButton, strings.santaAddLinkButton),
      );
      await tester.pumpAndSettle();
      expect(find.text(strings.santaLinkNotALink), findsOneWidget);

      await tester.enterText(editable(link), 'example.com/shop/grill-set');
      await tester.enterText(editable(name), 'Grill set');
      await tester.tap(
        find.widgetWithText(AppButton, strings.santaAddLinkButton),
      );
      await tester.pumpAndSettle();
      expect(find.text(strings.santaAddLinkSubtitle), findsNothing);
      final tile = onSanta(find.byType(AppLinkTile));
      expect(
        find.descendant(of: tile, matching: find.text('Grill set')),
        findsOneWidget,
      );
      expect(
        find.descendant(of: tile, matching: find.text('example.com')),
        findsOneWidget,
      );
      expect(world.santa.wishesSaved.last.links, const [
        WishLink(url: 'https://example.com/shop/grill-set', name: 'Grill set'),
      ]);
    });

    testWidgets('a tile opens its link, and its cross removes it', (
      tester,
    ) async {
      const grill = WishLink(url: 'https://example.com/grill', name: 'Grill');
      final world = await signedUp(
        tester,
        wish: const WishList(links: [grill]),
      );
      await tester.tap(onSanta(find.text('Grill')));
      await tester.pumpAndSettle();
      expect(world.links.opened, [grill.uri]);

      await tester.tap(
        onSanta(
          find.byWidgetPredicate(
            (widget) => widget is AppIcon && widget.icon == AppIcons.close,
          ),
        ),
      );
      await tester.pumpAndSettle();
      expect(onSanta(find.byType(AppLinkTile)), findsNothing);
      expect(world.santa.wishesSaved.last, const WishList());
    });

    testWidgets('a link the phone can\'t open says so', (tester) async {
      const grill = WishLink(url: 'https://example.com/grill', name: 'Grill');
      final world = await signedUp(
        tester,
        wish: const WishList(links: [grill]),
      );
      world.links.opens = false;
      await tester.tap(onSanta(find.text('Grill')));
      await tester.pumpAndSettle();
      expect(find.text(strings.santaLinkOpenFailed), findsOneWidget);
    });

    testWidgets('a save that fails says so; what you wrote stays', (
      tester,
    ) async {
      final world = await signedUp(tester);
      world.santa.wishFailure = const SantaFailure(SantaProblem.unreachable);
      await tester.enterText(editable(noteField), 'Wool socks');
      await tester.pump(WishTiming.saveAfter);
      await tester.pumpAndSettle();
      expect(find.text(strings.santaWishSaveFailed), findsOneWidget);
      expect(
        tester.widget<EditableText>(editable(noteField)).controller.text,
        'Wool socks',
      );
    });
  });

  group('after the draw', () {
    SantaWorld drawnFor(TestPerson me) => SantaWorld(me)
      ..santa.budgetCents = 3000
      ..answers({
        for (final p in [jordan, sam, alex]) p: SantaAnswer.joined,
        riley: SantaAnswer.notThisYear,
      })
      ..drawn()
      ..santa.wishes[sam.id] = const WishList(
        note: 'Hot sauce sampler',
        links: [
          WishLink(url: 'https://example.org/sauce', name: 'Hot sauce set'),
        ],
      );

    testWidgets('your match is hidden, with their wish list behind it, until '
        'you tap it (MvpSantaMatch, MvpSantaRevealed)', (tester) async {
      final world = drawnFor(jordan);
      await world.pump(tester);
      await world.open(tester, settle: false);
      await step(tester);

      expect(
        onSanta(find.text('\$30 limit · names are drawn · 3 are in')),
        findsOneWidget,
      );
      expect(onSanta(find.byType(MatchCard)), findsOneWidget);
      expect(
        onSanta(find.text(strings.santaTheirWishList.toUpperCase())),
        findsOneWidget,
      );
      expect(onSanta(find.text(strings.santaRevealToSee)), findsOneWidget);
      expect(onSanta(find.text('Hot sauce sampler')), findsNothing);
      expect(find.byType(AppChoice<SantaAnswer>), findsNothing);

      await tester.tap(onSanta(find.text(strings.santaMatchTapToReveal)));
      await step(tester);
      expect(onSanta(find.text('Sam')), findsOneWidget);
      expect(
        onSanta(find.text(strings.santaNamedWishList('Sam').toUpperCase())),
        findsOneWidget,
      );
      expect(onSanta(find.text('Hot sauce sampler')), findsOneWidget);
      expect(onSanta(find.text('Hot sauce set')), findsOneWidget);

      await tester.tap(onSanta(find.text(strings.santaMatchHide)));
      await step(tester);
      expect(onSanta(find.text(strings.santaRevealToSee)), findsOneWidget);
    });

    group('hides again when you leave', () {
      Future<SantaWorld> revealed(WidgetTester tester) async {
        final world = drawnFor(jordan);
        await world.pump(tester);
        await world.open(tester, settle: false);
        await step(tester);
        await tester.tap(onSanta(find.text(strings.santaMatchTapToReveal)));
        await step(tester);
        expect(onSanta(find.text(strings.santaRevealToSee)), findsNothing);
        return world;
      }

      testWidgets('to another tab', (tester) async {
        await revealed(tester);
        await tester.tap(tabBarLabel(strings.tabHome));
        await step(tester);
        await tester.tap(tabBarLabel(strings.tabEvents));
        await step(tester);
        expect(onSanta(find.text(strings.santaRevealToSee)), findsOneWidget);
      });

      testWidgets('by going back', (tester) async {
        final world = await revealed(tester);
        await tester.tap(onSanta(find.byType(TopBarBack)));
        await step(tester);
        expect(find.byType(SantaScreen), findsNothing);
        await world.open(tester, settle: false);
        await step(tester);
        expect(onSanta(find.text(strings.santaRevealToSee)), findsOneWidget);
      });

      testWidgets('to your wish list, over it', (tester) async {
        await revealed(tester);
        await tester.ensureVisible(
          onSanta(find.text(strings.santaWishRowNote)),
        );
        await tester.tap(onSanta(find.text(strings.santaWishRowNote)));
        // Hidden before the page slides over it: mid-slide, the match and
        // their list are already covered up.
        await tester.pump();
        await tester.pump(AppDurations.durationFast);
        expect(find.byType(SantaWishScreen), findsOneWidget);
        expect(onSanta(find.text(strings.santaRevealToSee)), findsOneWidget);
        expect(onSanta(find.text('Hot sauce sampler')), findsNothing);
        await step(tester);
        expect(find.byType(SantaWishScreen), findsOneWidget);
        await tester.tap(
          find.descendant(
            of: find.byType(SantaWishScreen),
            matching: find.byType(TopBarBack),
          ),
        );
        await step(tester);
        expect(onSanta(find.text(strings.santaRevealToSee)), findsOneWidget);
      });

      testWidgets('when the app goes to the background', (tester) async {
        await revealed(tester);
        tester.binding.handleAppLifecycleStateChanged(
          AppLifecycleState.inactive,
        );
        await tester.pump();
        tester.binding.handleAppLifecycleStateChanged(
          AppLifecycleState.resumed,
        );
        await step(tester);
        expect(onSanta(find.text(strings.santaRevealToSee)), findsOneWidget);
      });
    });

    testWidgets('your wish list is still yours to change after the draw', (
      tester,
    ) async {
      final world = drawnFor(jordan);
      await world.pump(tester);
      await world.open(tester, settle: false);
      await step(tester);
      await tester.ensureVisible(onSanta(find.text(strings.santaWishRowNote)));
      await tester.tap(onSanta(find.text(strings.santaWishRowNote)));
      await step(tester);
      final note = find.descendant(
        of: find.byType(SantaWishScreen),
        matching: find.widgetWithText(AppTextField, strings.santaWishNoteLabel),
      );
      await tester.enterText(editable(note), 'Board games');
      await tester.pump(WishTiming.saveAfter);
      await step(tester);
      expect(world.santa.wishesSaved.last, const WishList(note: 'Board games'));
    });

    testWidgets('a match who left the group shows as someone who left', (
      tester,
    ) async {
      final world = drawnFor(jordan);
      world.santa.matches[jordan.id] = 'someone-gone';
      await world.pump(tester);
      await world.open(tester, settle: false);
      await step(tester);
      await tester.tap(onSanta(find.text(strings.santaMatchTapToReveal)));
      await step(tester);
      expect(onSanta(find.text(strings.santaSomeoneWhoLeft)), findsOneWidget);
      expect(onSanta(find.text(strings.santaNoWishYet)), findsOneWidget);
      // Their list is just "Their wish list", not "Someone who left's".
      expect(
        onSanta(find.text(strings.santaTheirWishList.toUpperCase())),
        findsOneWidget,
      );
      expect(
        onSanta(
          find.text(
            strings
                .santaNamedWishList(strings.santaSomeoneWhoLeft)
                .toUpperCase(),
          ),
        ),
        findsNothing,
      );
      expect(tester.takeException(), isNull);
    });

    testWidgets('someone not in the draw sees names are drawn, and no match', (
      tester,
    ) async {
      final world = drawnFor(riley);
      await world.pump(tester);
      await world.open(tester);
      expect(onSanta(find.text(strings.santaNotInDrawTitle)), findsOneWidget);
      expect(find.byType(MatchCard), findsNothing);
      expect(find.byType(AppChoice<SantaAnswer>), findsNothing);
    });

    testWidgets('names drawn while the screen is open: the card rises in', (
      tester,
    ) async {
      final world = SantaWorld(jordan)
        ..answers({
          for (final p in [jordan, sam, alex]) p: SantaAnswer.joined,
        });
      await world.pump(tester);
      await world.open(tester);
      expect(find.byType(MatchCard), findsNothing);

      world.drawn();
      await tester.fling(
        onSanta(find.byType(Scrollable)).first,
        const Offset(0, 500),
        1000,
      );
      await step(tester);
      final card = tester.widget<MatchCard>(onSanta(find.byType(MatchCard)));
      expect(card.arrives, isTrue);
    });

    testWidgets('on the host\'s phone, setup stays while the draw plays, '
        'then the card rises in', (tester) async {
      final world = SantaWorld(sam)
        ..answers({
          for (final p in [jordan, sam, alex]) p: SantaAnswer.joined,
        });
      await world.pump(tester);
      await world.open(tester);
      final container = ProviderScope.containerOf(
        tester.element(find.byType(SantaScreen)),
      );
      final stage = container.read(
        santaDrawPlayingProvider(world.eventId).notifier,
      );
      stage.start();
      world.drawn();
      container.invalidate(santaDetailProvider(world.eventId));
      await step(tester);
      expect(find.byType(SantaHostSetup), findsOneWidget);
      expect(find.byType(MatchCard), findsNothing);

      stage.end();
      await step(tester);
      expect(find.byType(SantaHostSetup), findsNothing);
      final card = tester.widget<MatchCard>(onSanta(find.byType(MatchCard)));
      expect(card.arrives, isTrue);
    });

    testWidgets('scrolled down to Draw names, the host\'s card still arrives '
        'at the top', (tester) async {
      final world = SantaWorld(sam)
        ..answers({
          for (final p in [jordan, sam, alex]) p: SantaAnswer.joined,
        });
      // Small and large enough that the drawn page scrolls too, so an
      // offset kept from setup would leave the card's top under the bar.
      await world.pump(tester, phone: smallestPhone, textScale: 2);
      await world.open(tester);
      final list = onSanta(find.byType(Scrollable)).first;
      await tester.drag(list, const Offset(0, -120));
      await step(tester);
      expect(
        tester.state<ScrollableState>(list).position.pixels,
        greaterThan(0),
      );

      final container = ProviderScope.containerOf(
        tester.element(find.byType(SantaScreen)),
      );
      final stage = container.read(
        santaDrawPlayingProvider(world.eventId).notifier,
      );
      stage.start();
      world.drawn();
      container.invalidate(santaDetailProvider(world.eventId));
      await step(tester);
      stage.end();
      await step(tester);

      final drawnList = onSanta(find.byType(Scrollable)).first;
      expect(tester.state<ScrollableState>(drawnList).position.pixels, 0);
      final cardTop = tester.getTopLeft(onSanta(find.byType(MatchCard))).dy;
      final listTop = tester.getTopLeft(drawnList).dy;
      expect(cardTop, greaterThanOrEqualTo(listTop));
    });

    testWidgets('opened after the draw, the card is simply there', (
      tester,
    ) async {
      final world = drawnFor(jordan);
      await world.pump(tester);
      await world.open(tester, settle: false);
      await step(tester);
      final card = tester.widget<MatchCard>(onSanta(find.byType(MatchCard)));
      expect(card.arrives, isFalse);
    });
  });

  group('states', () {
    testWidgets('loading shows the skeleton, then the screen', (tester) async {
      final world = SantaWorld(jordan);
      world.santa.hold = Completer<void>();
      await world.pump(tester);
      await world.open(tester, settle: false);
      await tester.pump(LoadingTiming.quietFor * 2);
      expect(find.byType(SantaSkeleton), findsOneWidget);
      world.santa.hold!.complete();
      await tester.pumpAndSettle();
      expect(find.byType(SantaSkeleton), findsNothing);
      expect(onSanta(find.text(strings.santaAskTitle)), findsOneWidget);
    });

    testWidgets('a failed load says so, and Try again loads it', (
      tester,
    ) async {
      final world = SantaWorld(jordan);
      world.santa.loadFailure = const SantaFailure(SantaProblem.unreachable);
      await world.pump(tester);
      await world.open(tester);
      expect(onSanta(find.text(strings.santaLoadFailedTitle)), findsOneWidget);
      world.santa.loadFailure = null;
      await tester.tap(onSanta(find.text(strings.errorStateTryAgain)));
      await tester.pumpAndSettle();
      expect(onSanta(find.text(strings.santaAskTitle)), findsOneWidget);
    });

    testWidgets('Secret Santa switched off says so, with the way back', (
      tester,
    ) async {
      final world = SantaWorld(jordan);
      world.santa.on = false;
      await world.pump(tester);
      await world.open(tester);
      expect(onSanta(find.text(strings.santaOffTitle)), findsOneWidget);
      expect(
        onSanta(find.text(strings.eventNotFoundBack('Secret Santa swap'))),
        findsOneWidget,
      );
    });

    testWidgets('someone outside the group finds nothing', (tester) async {
      final world = SantaWorld(jordan);
      world.santa.loadFailure = const SantaFailure(SantaProblem.notFound);
      await world.pump(tester);
      await world.open(tester);
      expect(onSanta(find.text(strings.santaNotFoundTitle)), findsOneWidget);
    });

    testWidgets('a pull down that fails keeps what shows', (tester) async {
      final world = SantaWorld(jordan);
      await world.pump(tester);
      await world.open(tester);
      world.santa.loadFailure = const SantaFailure(SantaProblem.unreachable);
      await tester.fling(
        onSanta(find.byType(Scrollable)).first,
        const Offset(0, 500),
        1000,
      );
      await tester.pumpAndSettle();
      expect(find.text(strings.refreshFailed), findsOneWidget);
      expect(onSanta(find.text(strings.santaAskTitle)), findsOneWidget);
    });
  });
}
