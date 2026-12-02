// Cancel event from the host's More menu (MvpEventMenu, MvpEditCancel) and
// the cancelled event's page (MvpEventCancelled): it asks first, the toast
// says so, and the page strikes the event through, says who cancelled it
// and that everyone who replied has been told, reads "Who was coming" and
// can't be answered.
import 'package:flutter/rendering.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:rounds/core/theme/theme.dart';
import 'package:rounds/core/widgets/sheet/app_sheet_panel.dart';
import 'package:rounds/core/widgets/widgets.dart';
import 'package:rounds/features/event/cancelled_banner.dart';
import 'package:rounds/features/events/events_failure.dart';
import 'package:rounds/features/events/rsvp_response.dart';

import '../../support/app_harness.dart';
import 'event_test_kit.dart';

Future<void> openCancelFromMenu(WidgetTester tester) async {
  await tester.tap(moreButton);
  await tester.pumpAndSettle();
  await tester.tap(find.text(strings.eventCancel));
  await tester.pumpAndSettle();
}

Finder get sheet => find.byType(AppSheetPanel);

Finder inSheet(String text) =>
    find.descendant(of: sheet, matching: find.text(text));

Future<void> confirmCancel(WidgetTester tester) async {
  await tester.tap(inSheet(strings.eventCancelConfirm));
  await tester.pumpAndSettle();
}

/// Waits for [message]'s toast to have come in, checks it is there, then
/// lets everything settle: a confirm toast goes again by itself.
Future<void> seeToast(WidgetTester tester, String message) async {
  await tester.pump();
  await tester.pump(AppDurations.durationBase);
  await tester.pump(AppDurations.durationBase);
  expect(find.text(message), findsOneWidget);
  await tester.pumpAndSettle();
}

/// Cancel event in the sheet, and its "Friendsgiving cancelled".
Future<void> confirmAndSeeToast(WidgetTester tester) async {
  await tester.tap(inSheet(strings.eventCancelConfirm));
  await seeToast(tester, strings.eventCancelDone('Friendsgiving'));
}

/// The style of the page's title.
TextStyle? titleStyle(WidgetTester tester, String title) {
  final paragraph = tester.renderObject<RenderParagraph>(
    onEvent(find.text(title)).first,
  );
  return paragraph.text.style;
}

void main() {
  testWidgets('More\'s Cancel event asks first: "Cancel Friendsgiving?", '
      '"Everyone who was invited will be told. The chat goes with it. This '
      'can\'t be undone.", a '
      'danger Cancel event over Keep event', (tester) async {
    final world = EventWorld(jordan);
    final id = world.friendsgiving();
    await world.pump(tester);
    await openEvent(tester, id);
    await openCancelFromMenu(tester);

    expect(sheet, findsOneWidget);
    expect(inSheet('Cancel Friendsgiving?'), findsOneWidget);
    // Pushes tell them (Sprint 6), so the board's first sentence is back,
    // and cancelling deletes the chat (Sprint 9), so is its part of the
    // second.
    expect(
      inSheet(
        'Everyone who was invited will be told. The chat goes with it. '
        'This can’t be undone.',
      ),
      findsOneWidget,
    );
    // Decision 5: the part that doesn't exist yet isn't promised.
    expect(find.textContaining('bring list'), findsNothing);
    final buttons = tester.widgetList<AppButton>(
      find.descendant(of: sheet, matching: find.byType(AppButton)),
    );
    expect(
      [for (final button in buttons) button.label],
      [strings.eventCancelConfirm, strings.eventCancelKeep],
    );
    expect(buttons.first.tone, AppButtonTone.danger);
    expect(buttons.last.tone, AppButtonTone.ghost);

    await tester.tap(inSheet(strings.eventCancelKeep));
    await tester.pumpAndSettle();
    expect(sheet, findsNothing);
    expect(world.events.cancelled, isEmpty);
    expect(world.events.eventWith(id)!.isCancelled, isFalse);
  });

  testWidgets('Cancel event cancels it, says "Friendsgiving cancelled", '
      'and the page strikes it through with no RSVP and no More', (
    tester,
  ) async {
    final world = EventWorld(jordan);
    final id = world.friendsgiving();
    world.answers(id, {alex: RsvpResponse.going, sam: RsvpResponse.maybe});
    await world.pump(tester);
    await openEvent(tester, id);
    expect(onEvent(find.byType(AppChoice<RsvpResponse>)), findsOneWidget);

    await openCancelFromMenu(tester);
    await confirmAndSeeToast(tester);

    expect(world.events.cancelled, [id]);
    expect(world.events.eventWith(id)!.isCancelled, isTrue);
    expect(onEvent(find.byType(CancelledBanner)), findsOneWidget);
    expect(onEvent(find.text(strings.eventCancelledBannerYou)), findsOneWidget);
    expect(
      find.descendant(
        of: onEvent(find.byType(CancelledBanner)),
        matching: find.text('Everyone who replied has been told.'),
      ),
      findsOneWidget,
    );
    expect(onEvent(find.text(strings.eventWhoWasComing)), findsOneWidget);
    expect(onEvent(find.text(strings.eventWhosComing)), findsNothing);
    expect(onEvent(find.byType(AppChoice<RsvpResponse>)), findsNothing);
    expect(moreButton, findsNothing);
    final style = titleStyle(tester, 'Friendsgiving');
    expect(style?.decoration, TextDecoration.lineThrough);
  });

  testWidgets('a friend reads who cancelled it, and can\'t answer', (
    tester,
  ) async {
    final world = EventWorld(alex);
    final id = world.friendsgiving();
    await world.events.cancelAs(id, jordan.id);
    await world.pump(tester);
    await openEvent(tester, id);

    expect(
      onEvent(find.text(strings.eventCancelledBanner('Jordan'))),
      findsOneWidget,
    );
    expect(onEvent(find.byType(AppChoice<RsvpResponse>)), findsNothing);
    expect(onEvent(find.text(strings.eventWhoWasComing)), findsOneWidget);
    expect(moreButton, findsNothing);
  });

  testWidgets('after the draw it is refused (RD009): the toast says why and '
      'the event stays as it was', (tester) async {
    final world = EventWorld(jordan);
    final id = world.friendsgiving();
    world.events.drawn.add(id);
    await world.pump(tester);
    await openEvent(tester, id);
    await openCancelFromMenu(tester);
    await confirmCancel(tester);

    expect(find.text(strings.eventCancelDrawn), findsOneWidget);
    expect(find.text(strings.eventCancelDone('Friendsgiving')), findsNothing);
    expect(world.events.eventWith(id)!.isCancelled, isFalse);
    expect(onEvent(find.byType(CancelledBanner)), findsNothing);
    expect(onEvent(find.byType(AppChoice<RsvpResponse>)), findsOneWidget);

    // Retry reads the event again; it doesn't send the cancel again.
    final reads = world.events.eventsAsked.length;
    await tester.tap(find.text(strings.toastRetry));
    await tester.pumpAndSettle();
    expect(world.events.eventsAsked.length, greaterThan(reads));
    expect(world.events.cancelled, [id]);
  });

  testWidgets('one that didn\'t get through says so, and Retry sends it '
      'again without asking twice', (tester) async {
    final world = EventWorld(jordan);
    final id = world.friendsgiving();
    world.events.cancelFailure = const EventsFailure(EventsProblem.unreachable);
    await world.pump(tester);
    await openEvent(tester, id);
    await openCancelFromMenu(tester);
    await confirmCancel(tester);
    expect(find.text(strings.eventCancelFailed), findsOneWidget);
    expect(world.events.eventWith(id)!.isCancelled, isFalse);

    world.events.cancelFailure = null;
    await tester.tap(find.text(strings.toastRetry));
    await seeToast(tester, strings.eventCancelDone('Friendsgiving'));
    expect(sheet, findsNothing);
    expect(world.events.cancelled, [id, id]);
    expect(world.events.eventWith(id)!.isCancelled, isTrue);
  });
}
