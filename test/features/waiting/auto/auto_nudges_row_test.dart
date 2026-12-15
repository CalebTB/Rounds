// nudges-1 Part C, Builds 4: the Automatic nudges row on Who hasn't and its
// sheet (V2NudgeWho, V2NudgeAuto). Off until the host turns it on, for this
// event only; every switch and pace saves at once with all five choices,
// and the row behind takes it; a change that didn't save goes back with a
// problem toast.
import 'dart:async';

import 'package:flutter_test/flutter_test.dart';
import 'package:rounds/core/widgets/widgets.dart';
import 'package:rounds/features/waiting/auto/auto_nudges.dart';
import 'package:rounds/features/waiting/auto/auto_nudges_sheet.dart';
import 'package:rounds/features/waiting/auto/auto_nudges_tile.dart';

import '../../../support/app_harness.dart' show strings;
import '../../../support/fake_auto_nudges_repository.dart';
import 'auto_nudges_kit.dart';

const answersAndPayments = AutoNudges(
  answers: true,
  payments: true,
  bring: false,
  pace: AutoNudgePace.everyTwoDays,
);

Finder switchOf(String title) => find.byWidgetPredicate(
  (widget) => widget is AppSwitch && widget.semanticLabel == title,
);

bool isOn(WidgetTester tester, String title) =>
    tester.widget<AppSwitch>(switchOf(title)).value;

Finder tickOn(String pace) => find.descendant(
  of: find.widgetWithText(AutoNudgesTile, pace),
  matching: find.byType(AppIcon),
);

Future<void> openSheet(WidgetTester tester) async {
  await tester.tap(find.text(strings.autoNudgesTitle));
  await tester.pumpAndSettle();
}

void main() {
  testWidgets('off until the host turns it on: "Off. Rounds can ask for '
      'you."', (tester) async {
    await pumpAutoRow(tester, FakeAutoNudgesRepository());
    expect(find.text('Automatic nudges'), findsOneWidget);
    expect(find.text('Off. Rounds can ask for you.'), findsOneWidget);
  });

  testWidgets('once on, the row says what and how often (V2NudgeAuto)', (
    tester,
  ) async {
    await pumpAutoRow(
      tester,
      FakeAutoNudgesRepository(events: {eventId: answersAndPayments}),
    );
    expect(
      find.text('On. Answers and payments, every 2 days at most.'),
      findsOneWidget,
    );
  });

  testWidgets('the sheet draws the board: three switches, three paces, the '
      'limits, for this event only', (tester) async {
    await pumpAutoRow(
      tester,
      FakeAutoNudgesRepository(events: {eventId: answersAndPayments}),
    );
    await openSheet(tester);
    expect(find.byType(AutoNudgesChoices), findsOneWidget);
    expect(
      find.text('Rounds asks for you, for Friendsgiving only.'),
      findsOneWidget,
    );
    expect(isOn(tester, 'Answers'), isTrue);
    expect(isOn(tester, 'Payments'), isTrue);
    expect(isOn(tester, 'The bring list'), isFalse);
    expect(find.text('HOW OFTEN AT MOST'), findsOneWidget);
    for (final words in [
      'Once a day',
      'The most Rounds will ask',
      'Every 2 days',
      'A gentler pace',
      'Once a week',
      'For plans that are far off',
      'Three asks at most for each thing. Answers and the bring list stop '
          'when the event starts.',
    ]) {
      expect(find.text(words), findsOneWidget, reason: words);
    }
    expect(tickOn('Every 2 days'), findsOneWidget);
    expect(tickOn('Once a day'), findsNothing);
    expect(tickOn('Once a week'), findsNothing);
  });

  testWidgets('a switch saves at once with all five choices, and the row '
      'behind takes it', (tester) async {
    final repository = FakeAutoNudgesRepository();
    await pumpAutoRow(tester, repository);
    await openSheet(tester);
    await tester.tap(switchOf('Answers'));
    await tester.pumpAndSettle();
    expect(repository.saves.single.eventId, eventId);
    expect(
      repository.saves.single.nudges,
      AutoNudges.off.copyWith(answers: true),
    );
    expect(
      find.text('On. Answers, every 2 days at most.'),
      findsOneWidget,
      reason: 'the row under the sheet',
    );
  });

  testWidgets('a pace saves at once and moves the tick', (tester) async {
    final repository = FakeAutoNudgesRepository(
      events: {eventId: answersAndPayments},
    );
    await pumpAutoRow(tester, repository);
    await openSheet(tester);
    await tester.tap(find.text('Once a week'));
    await tester.pumpAndSettle();
    expect(tickOn('Once a week'), findsOneWidget);
    expect(tickOn('Every 2 days'), findsNothing);
    expect(repository.saves.single.nudges.pace, AutoNudgePace.weekly);
    expect(repository.saves.single.nudges.answers, isTrue);
    expect(
      find.text('On. Answers and payments, once a week at most.'),
      findsOneWidget,
    );
  });

  testWidgets('a change that didn\'t save goes back, and Retry sends it '
      'again', (tester) async {
    final repository = FakeAutoNudgesRepository()
      ..saveFailure = Exception('offline');
    await pumpAutoRow(tester, repository);
    await openSheet(tester);
    await tester.tap(switchOf('Payments'));
    await tester.pumpAndSettle();
    expect(isOn(tester, 'Payments'), isFalse);
    expect(
      find.text(
        'Couldn’t change automatic nudges. Check your connection and try '
        'again.',
      ),
      findsOneWidget,
    );
    repository.saveFailure = null;
    await tester.tap(find.text(strings.toastRetry));
    await tester.pumpAndSettle();
    expect(isOn(tester, 'Payments'), isTrue);
    expect(repository.events[eventId]!.payments, isTrue);
  });

  testWidgets('a switch moves before the server answers', (tester) async {
    final repository = FakeAutoNudgesRepository()..hold = Completer<void>();
    await pumpAutoRow(tester, repository);
    await openSheet(tester);
    await tester.tap(switchOf('The bring list'));
    await tester.pumpAndSettle();
    expect(isOn(tester, 'The bring list'), isTrue);
    repository.hold!.complete();
    await tester.pumpAndSettle();
    expect(isOn(tester, 'The bring list'), isTrue);
  });

  testWidgets('choices that couldn\'t be read say so, and a tap reads them '
      'again', (tester) async {
    final repository = FakeAutoNudgesRepository()
      ..readFailure = Exception('offline');
    await pumpAutoRow(tester, repository);
    expect(find.text('Couldn’t load this. Tap to try again.'), findsOneWidget);
    repository.readFailure = null;
    await tester.tap(find.text(strings.autoNudgesTitle));
    await tester.pumpAndSettle();
    expect(find.text('Off. Rounds can ask for you.'), findsOneWidget);
    expect(find.byType(AutoNudgesChoices), findsNothing);
  });

  testWidgets('the sheet holds at the largest text on a small phone', (
    tester,
  ) async {
    await pumpAutoRow(
      tester,
      FakeAutoNudgesRepository(events: {eventId: answersAndPayments}),
      textScale: 2,
      width: 320,
    );
    await openSheet(tester);
    expect(tester.takeException(), isNull);
    await tester.drag(find.text('Answers'), const Offset(0, -600));
    await tester.pumpAndSettle();
    expect(tester.takeException(), isNull);
  });
}
