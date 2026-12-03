// Edit event's Cancel event row (MvpEditCancel; Sprint 5, decision 9),
// and a save refused because the event was cancelled meanwhile (RD015) or
// its names are drawn (RD009).
import 'package:flutter_test/flutter_test.dart';
import 'package:rounds/core/theme/theme.dart';
import 'package:rounds/core/widgets/sheet/app_sheet_panel.dart';
import 'package:rounds/core/widgets/widgets.dart';
import 'package:rounds/features/event/cancelled_banner.dart';
import 'package:rounds/features/events/events_failure.dart';

import '../../support/app_harness.dart';
import 'event_form_support.dart';

Finder get cancelRow => find.widgetWithText(AppListRow, strings.eventCancel);

Finder inSheet(String text) =>
    find.descendant(of: find.byType(AppSheetPanel), matching: find.text(text));

Future<void> seeToast(WidgetTester tester, String message) async {
  await tester.pump();
  await tester.pump(AppDurations.durationBase);
  await tester.pump(AppDurations.durationBase);
  expect(find.text(message), findsOneWidget);
  await tester.pumpAndSettle();
}

void main() {
  testWidgets('the danger row at the bottom asks as More does; Keep event '
      'leaves the form as it was', (tester) async {
    final world = FormWorld();
    final id = world.addSamsEvent();
    await world.pump(tester);
    await openEdit(tester, id);
    final row = tester.widget<AppListRow>(cancelRow);
    expect(row.destructive, isTrue);

    await tapShown(tester, cancelRow);
    expect(inSheet('Cancel Friendsgiving?'), findsOneWidget);
    expect(
      inSheet(
        'Everyone who was invited will be told. The chat and the bring list '
        'go with it. This can’t be undone.',
      ),
      findsOneWidget,
    );
    await tester.tap(inSheet(strings.eventCancelKeep));
    await tester.pumpAndSettle();
    expect(editScreen, findsOneWidget);
    expect(world.events.cancelled, isEmpty);
  });

  testWidgets('Cancel event closes the form, back to the event page, which '
      'shows it cancelled and says so', (tester) async {
    final world = FormWorld();
    final id = world.addSamsEvent();
    await world.pump(tester);
    await openEdit(tester, id);
    // Something typed is thrown away without asking: the event is gone.
    await type(tester, nameField, 'Friendsgiving!');
    await tapShown(tester, cancelRow);
    await tester.tap(inSheet(strings.eventCancelConfirm));
    await seeToast(tester, strings.eventCancelDone('Friendsgiving'));

    expect(editScreen, findsNothing);
    expect(world.events.cancelled, [id]);
    expect(world.events.updated, isEmpty);
    expect(find.byType(CancelledBanner), findsOneWidget);
  });

  testWidgets('a save refused because it was cancelled meanwhile (RD015) '
      'closes the form and says the changes weren\'t saved', (tester) async {
    final world = FormWorld();
    final id = world.addSamsEvent();
    await world.pump(tester);
    await openEdit(tester, id);
    world.events.updateFailure = const EventsFailure(EventsProblem.cancelled);
    await type(tester, nameField, 'Friendsgiving!');
    await tapShown(tester, mainButton);
    await tester.pumpAndSettle();

    expect(editScreen, findsNothing);
    expect(find.text(strings.eventFormCancelledRefused), findsOneWidget);
  });

  testWidgets('a save turning Secret Santa off after the draw (RD009) says '
      'so, and keeps the form', (tester) async {
    final world = FormWorld();
    final id = world.addSamsEvent(secretSanta: true);
    await world.pump(tester);
    await openEdit(tester, id);
    world.events.updateFailure = const EventsFailure(
      EventsProblem.alreadyDrawn,
    );
    await tapShown(tester, santaSwitch);
    await tapShown(tester, mainButton);
    await tester.pumpAndSettle();

    expect(editScreen, findsOneWidget);
    expect(find.text(strings.eventFormDrawnRefused), findsOneWidget);
    expect(find.text(strings.toastRetry), findsOneWidget);
  });
}
