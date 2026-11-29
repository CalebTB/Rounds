// Host setup's Draw names around what else is happening (MvpSantaHost,
// Motion 24): a tap right after typing the gift limit, a limit that
// doesn't save, the limits still loading, a pair's × while a pair saves,
// the setup's height while the ring plays, and the Secret Santa read
// again after the draw failing.
import 'dart:async';

import 'package:flutter_test/flutter_test.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';
import 'package:rounds/core/theme/theme.dart';
import 'package:rounds/core/widgets/sheet/app_sheet_panel.dart';
import 'package:rounds/core/widgets/widgets.dart';
import 'package:rounds/features/santa/data/santa_failure.dart';
import 'package:rounds/features/santa/host/santa_host_setup.dart';
import 'package:rounds/features/santa/models/santa_answer.dart';
import 'package:rounds/features/santa/state/santa_providers.dart';
import 'package:rounds/features/santa/widgets/drawing_names.dart';

import '../../../support/fake_limits_repository.dart';
import '../santa_widgets_kit.dart' show frames;
import 'host_kit.dart';

Finder get _giftField => find.byType(TextField);

bool _enabled(WidgetTester tester) =>
    tester
        .widget<AppButton>(
          find
              .ancestor(
                of: find.text(strings.santaHostDrawNames),
                matching: find.byType(AppButton),
              )
              .first,
        )
        .onPressed !=
    null;

Future<void> _confirmDraw(WidgetTester tester) async {
  await tester.tap(find.text(strings.santaHostDrawNames));
  await tester.pumpAndSettle();
  await tester.tap(find.text(strings.santaHostDrawNames).last);
  await tester.pump();
}

Future<void> _playRing(WidgetTester tester) async {
  await frames(tester, const Duration(seconds: 3));
  await tester.pumpAndSettle();
}

String get _pairLabel => strings.santaHostRemovePair(
  strings.santaHostPairNames(jordan.firstName, alex.firstName),
);

void main() {
  testWidgets('a tap on Draw names straight after typing the limit lands', (
    tester,
  ) async {
    final santa = theSwap();
    await pumpHostSetup(tester, santa);
    santa.hold = Completer<void>();
    await tester.tap(find.text(strings.santaHostGiftLimit));
    await tester.pump();
    await tester.enterText(_giftField, '25');
    await tester.pump();

    // The finger going down leaves the field, which starts the save; the
    // finger lifting is still Draw names' tap.
    await tester.tap(find.text(strings.santaHostDrawNames));
    await tester.pumpAndSettle();
    expect(santa.limitsSet, [25]);
    expect(find.text(strings.santaHostDrawTitle(3)), findsOneWidget);

    santa.hold!.complete();
    santa.hold = null;
    await tester.pumpAndSettle();
  });

  testWidgets('a tap on Add a pair straight after typing the limit lands', (
    tester,
  ) async {
    final santa = theSwap();
    await pumpHostSetup(tester, santa);
    santa.hold = Completer<void>();
    await tester.tap(find.text(strings.santaHostGiftLimit));
    await tester.pump();
    await tester.enterText(_giftField, '25');
    await tester.pump();

    await tester.tap(find.text(strings.santaHostAddPair));
    await tester.pumpAndSettle();
    expect(santa.limitsSet, [25]);
    expect(find.byType(AppSheetPanel), findsOneWidget);

    santa.hold!.complete();
    santa.hold = null;
    await tester.pumpAndSettle();
  });

  testWidgets('a limit that does not save stops the draw, and says so once', (
    tester,
  ) async {
    final santa = theSwap();
    await pumpHostSetup(tester, santa);
    santa.hold = Completer<void>();
    await tester.tap(find.text(strings.santaHostGiftLimit));
    await tester.pump();
    await tester.enterText(_giftField, '25');
    await tester.testTextInput.receiveAction(TextInputAction.done);
    await tester.pump();
    await _confirmDraw(tester);
    await tester.pump(const Duration(milliseconds: 100));
    expect(find.byType(DrawingNames), findsOneWidget);

    santa.setupFailure = const SantaFailure(SantaProblem.unreachable);
    santa.hold!.complete();
    santa.hold = null;
    await _playRing(tester);

    expect(santa.draws, 0);
    expect(santa.drawnAt, isNull);
    expect(find.byType(DrawingNames), findsNothing);
    expect(find.text(strings.santaHostDrawNames), findsOneWidget);
    expect(find.text(strings.santaHostGiftLimitFailed), findsOneWidget);
    expect(find.text(strings.santaHostDrawFailed), findsNothing);
  });

  testWidgets('Draw names waits until the limits say the fewest it takes', (
    tester,
  ) async {
    final limits = FakeLimitsRepository()..hold = Completer<void>();
    await pumpHostSetup(tester, theSwap(), limits: limits);
    expect(_enabled(tester), isFalse);
    expect(find.text(strings.santaHostDrawLocks), findsOneWidget);

    limits.hold!.complete();
    await tester.pumpAndSettle();
    expect(_enabled(tester), isTrue);
    expect(find.text(strings.santaHostDrawHint(3)), findsOneWidget);
  });

  testWidgets("while a pair saves, its × is dimmed and heard as disabled", (
    tester,
  ) async {
    final santa = theSwap();
    await pumpHostSetup(tester, santa);
    final cross = find.bySemanticsLabel(_pairLabel);
    expect(
      tester.getSemantics(cross),
      isSemantics(isEnabled: true, hasTapAction: true),
    );

    santa.hold = Completer<void>();
    await tester.tap(cross);
    await tester.pump();
    expect(
      tester.getSemantics(cross),
      isSemantics(hasEnabledState: true, isEnabled: false, hasTapAction: false),
    );
    final dim = tester.widget<Opacity>(
      find.descendant(
        of: find.byType(AppRowClear),
        matching: find.byType(Opacity),
      ),
    );
    expect(dim.opacity, ComponentAmounts.subtleDisabledOpacity);

    santa.hold!.complete();
    santa.hold = null;
    await tester.pumpAndSettle();
  });

  testWidgets('the setup keeps its height while the ring plays', (
    tester,
  ) async {
    final santa = theSwap()
      ..drawFailure = const SantaFailure(SantaProblem.unreachable);
    await pumpHostSetup(tester, santa);
    final setup = tester.getSize(find.byType(SantaHostSetup)).height;

    await _confirmDraw(tester);
    for (var i = 0; i < 12; i++) {
      await tester.pump(AppDurations.durationStagger);
      expect(
        tester.getSize(find.byType(SantaHostSetup)).height,
        moreOrLessEquals(setup),
      );
    }
    // The setup has faded out: only the ring is left, in the setup's room.
    expect(_giftField, findsNothing);
    expect(find.byType(DrawingNames), findsOneWidget);
    await _playRing(tester);
    expect(
      tester.getSize(find.byType(SantaHostSetup)).height,
      moreOrLessEquals(setup),
    );
  });

  testWidgets('drawn, but the read after it fails: a toast reads it again', (
    tester,
  ) async {
    final santa = theSwap();
    await pumpHostSetup(tester, santa);
    santa.loadFailure = const SantaFailure(SantaProblem.unreachable);
    await _confirmDraw(tester);
    await _playRing(tester);

    expect(santa.drawnAt, isNotNull);
    expect(find.text(drawnMarker), findsNothing);
    expect(find.text(strings.refreshFailed), findsOneWidget);

    santa.loadFailure = null;
    await tester.tap(find.text(strings.toastRetry));
    await tester.pumpAndSettle();
    expect(find.text(drawnMarker), findsOneWidget);
  });

  testWidgets('the pairs-make-it-impossible line goes once who is in changes', (
    tester,
  ) async {
    final santa = theSwap()
      ..drawFailure = const SantaFailure(SantaProblem.impossible);
    await pumpHostSetup(tester, santa);
    await _confirmDraw(tester);
    await _playRing(tester);
    expect(find.text(strings.santaHostPairsImpossible), findsOneWidget);

    // Riley says I'm in on their phone; the pairs are as they were.
    santa.answers[riley.id] = SantaAnswer.joined;
    final container = ProviderScope.containerOf(
      tester.element(find.byType(SantaHostSetup)),
    );
    await container.refresh(santaDetailProvider(swapId).future);
    await tester.pumpAndSettle();
    expect(santa.pairs, isNotEmpty);
    expect(find.text(strings.santaHostPairsImpossible), findsNothing);
  });
}
