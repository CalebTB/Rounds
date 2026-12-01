// Nudge on Secret Santa host setup (MvpSantaHost, "Alex hasn't answered ·
// Nudge"; Sprint 6): on each row of someone who hasn't answered but the
// host's own, only while the event is on, before the draw. A tap sends a
// santa nudge at once and it turns to Nudged, as it reads for anyone
// nudged in the last day; each way a nudge can be refused says so.
import 'package:flutter_test/flutter_test.dart';
import 'package:rounds/core/theme/theme.dart';
import 'package:rounds/core/widgets/widgets.dart';
import 'package:rounds/features/nudge/nudge_failure.dart';
import 'package:rounds/features/nudge/nudge_kind.dart';
import 'package:rounds/features/santa/models/santa_answer.dart';

import '../../../support/fake_nudge_repository.dart';
import 'host_kit.dart';

/// The Nudge on the row that reads [words].
Finder nudgeOn(String words) => find.descendant(
  // The row: the nearest box with its hairline.
  of: find.ancestor(of: find.text(words), matching: find.byType(RowHairline)),
  matching: find.byType(NudgeButton),
);

String rileyRow() => strings.santaHostNotAnswered(riley.firstName);
String caseyRow() => strings.santaHostNotAnswered(casey.firstName);

NudgeButtonState stateOn(WidgetTester tester, String words) =>
    tester.widget<NudgeButton>(nudgeOn(words)).state;

/// Taps the Nudge on [words]'s row and lets it land, catching a toast
/// that leaves by itself while it shows.
Future<void> tapNudge(WidgetTester tester, String words) async {
  await tester.ensureVisible(nudgeOn(words));
  await tester.pumpAndSettle();
  await tester.tap(nudgeOn(words));
  await tester.pump();
  await tester.pump(AppDurations.durationSlow);
  await tester.pump(AppDurations.durationBase);
}

void main() {
  testWidgets('each person who hasn\'t answered has Nudge; the host\'s own '
      'row has none', (tester) async {
    final santa = theSwap()..answers.remove(sam.id);
    await pumpHostSetup(tester, santa);
    expect(nudgeOn(rileyRow()), findsOneWidget);
    expect(nudgeOn(caseyRow()), findsOneWidget);
    expect(nudgeOn(strings.santaHostYouNotAnswered), findsNothing);
    expect(find.byType(NudgeButton), findsNWidgets(2));
  });

  testWidgets('a cancelled or past event has no Nudge', (tester) async {
    await pumpHostSetup(tester, theSwap(), eventOn: false);
    expect(find.text(rileyRow()), findsOneWidget);
    expect(find.byType(NudgeButton), findsNothing);
  });

  testWidgets('a tap sends a Secret Santa nudge at once, and it turns to '
      'Nudged', (tester) async {
    final nudges = FakeNudgeRepository();
    await pumpHostSetup(tester, theSwap(), nudges: nudges);
    await tapNudge(tester, rileyRow());
    await tester.pumpAndSettle();
    expect(nudges.sent, [
      (eventId: swapId, personId: riley.id, kind: NudgeKind.santa),
    ]);
    expect(stateOn(tester, rileyRow()), NudgeButtonState.nudged);
    expect(stateOn(tester, caseyRow()), NudgeButtonState.ready);
  });

  testWidgets('someone nudged in the last day reads Nudged; a reply nudge '
      'doesn\'t count', (tester) async {
    final nudges = FakeNudgeRepository()
      ..nudgedBefore.addAll({
        (eventId: swapId, personId: casey.id, kind: NudgeKind.santa),
        (eventId: swapId, personId: riley.id, kind: NudgeKind.rsvp),
      });
    await pumpHostSetup(tester, theSwap(), nudges: nudges);
    expect(stateOn(tester, caseyRow()), NudgeButtonState.nudged);
    expect(stateOn(tester, rileyRow()), NudgeButtonState.ready);
  });

  group('refused', () {
    testWidgets('already nudged today: it turns to Nudged and says so', (
      tester,
    ) async {
      final nudges = FakeNudgeRepository()..sendFailure = NudgeProblem.tooSoon;
      await pumpHostSetup(tester, theSwap(), nudges: nudges);
      await tapNudge(tester, caseyRow());
      expect(find.text(strings.nudgeTooSoon(casey.firstName)), findsOneWidget);
      expect(stateOn(tester, caseyRow()), NudgeButtonState.nudged);
      await tester.pumpAndSettle();
    });

    testWidgets('nothing to nudge, as they just answered: Secret Santa is '
        'read again and says so', (tester) async {
      final santa = theSwap();
      final nudges = FakeNudgeRepository()
        ..sendFailure = NudgeProblem.nothingToNudge;
      await pumpHostSetup(tester, santa, nudges: nudges);
      // Riley says "I'm in" on their own phone before the nudge lands.
      santa.answers[riley.id] = SantaAnswer.joined;
      await tapNudge(tester, rileyRow());
      expect(find.text(strings.nudgeAnswered(riley.firstName)), findsOneWidget);
      await tester.pumpAndSettle();
      expect(find.text(rileyRow()), findsNothing);
      expect(find.text(strings.santaHostInCount(4)), findsOneWidget);
      expect(find.byType(NudgeButton), findsOneWidget);
    });

    testWidgets('no connection: Nudge comes back, and Retry sends it', (
      tester,
    ) async {
      final nudges = FakeNudgeRepository()
        ..sendFailure = NudgeProblem.unreachable;
      await pumpHostSetup(tester, theSwap(), nudges: nudges);
      await tapNudge(tester, rileyRow());
      await tester.pumpAndSettle();
      expect(find.text(strings.nudgeFailed(riley.firstName)), findsOneWidget);
      expect(stateOn(tester, rileyRow()), NudgeButtonState.ready);

      nudges.sendFailure = null;
      await tester.tap(find.text(strings.toastRetry));
      await tester.pumpAndSettle();
      expect(nudges.sent, hasLength(1));
      expect(stateOn(tester, rileyRow()), NudgeButtonState.nudged);
    });

    testWidgets('names drawn meanwhile: it says so, and Retry reads Secret '
        'Santa again', (tester) async {
      final santa = theSwap();
      final nudges = FakeNudgeRepository()
        ..sendFailure = NudgeProblem.alreadyDrawn;
      await pumpHostSetup(tester, santa, nudges: nudges);
      await tapNudge(tester, rileyRow());
      await tester.pumpAndSettle();
      expect(find.text(strings.nudgeDrawn(riley.firstName)), findsOneWidget);
      expect(stateOn(tester, rileyRow()), NudgeButtonState.ready);

      santa.drawnAt = DateTime.utc(2026, 12, 1);
      await tester.tap(find.text(strings.toastRetry));
      await tester.pumpAndSettle();
      expect(find.text(drawnMarker), findsOneWidget);
    });
  });
}
