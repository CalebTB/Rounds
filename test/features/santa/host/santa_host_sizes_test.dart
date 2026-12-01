// Host setup, Who's in with Nudge and Nudged, its Add a pair sheet and its
// Draw names sheet on the small
// and the large phone at 1x, 2x and 3.1x (decision 28): every line on
// screen and never a word broken.
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:rounds/core/widgets/widgets.dart';
import 'package:rounds/features/nudge/nudge_kind.dart';
import 'package:rounds/features/santa/data/santa_failure.dart';
import 'package:rounds/features/santa/models/santa_answer.dart';

import '../../../core/widgets/harness.dart' show largePhone, smallPhone;
import '../../../support/app_harness.dart' show phoneTextScales;
import '../../../support/fake_nudge_repository.dart';
import '../../../support/reachable.dart';
import '../../../support/real_font.dart';
import '../santa_widgets_kit.dart' show frames;
import 'host_kit.dart';

void main() {
  setUpAll(loadRoboto);

  for (final width in [smallPhone, largePhone]) {
    for (final scale in phoneTextScales) {
      final at = 'at $width wide and ${scale}x text';

      testWidgets('host setup holds $at', (tester) async {
        final santa = theSwap()..budgetCents = 100000;
        await pumpHostSetup(tester, santa, width: width, textScale: scale);
        expect(tester.takeException(), isNull);
        for (final words in [
          strings.santaHostGiftLimit,
          strings.santaHostPairNames(jordan.firstName, alex.firstName),
          strings.santaHostAddPair,
          strings.santaHostInCount(3),
          strings.santaHostNotAnswered(riley.firstName),
          strings.santaHostDrawHint(3),
        ]) {
          await expectReachable(tester, find.text(words), tappable: false);
        }
        await expectReachable(tester, find.text(strings.santaHostDrawNames));
        final limit = find.byType(EditableText);
        expect(
          tester.widget<EditableText>(limit).controller.text,
          strings.santaHostDollars('1000'),
        );
        await expectReachable(tester, limit, tappable: false);
        expectNoBrokenWords(tester);
      });

      testWidgets('Who\'s in with Nudge and Nudged holds $at', (tester) async {
        final nudges = FakeNudgeRepository()
          ..nudgedBefore.add((
            eventId: swapId,
            personId: casey.id,
            kind: NudgeKind.santa,
          ));
        await pumpHostSetup(
          tester,
          theSwap(),
          nudges: nudges,
          width: width,
          textScale: scale,
        );
        expect(tester.takeException(), isNull);
        final buttons = find.byType(NudgeButton);
        expect(buttons, findsNWidgets(2));
        for (final button in [buttons.first, buttons.last]) {
          await expectReachable(tester, button, whole: true);
        }
        for (final words in [
          strings.santaHostNotAnswered(riley.firstName),
          strings.santaHostNotAnswered(casey.firstName),
        ]) {
          await expectReachable(tester, find.text(words), tappable: false);
        }
        expectNoBrokenWords(tester);
      });

      testWidgets('the impossible-pairs line holds $at', (tester) async {
        final santa = theSwap()
          ..drawFailure = const SantaFailure(SantaProblem.impossible);
        await pumpHostSetup(tester, santa, width: width, textScale: scale);
        await tester.ensureVisible(find.text(strings.santaHostDrawNames));
        await tester.pumpAndSettle();
        await tester.tap(find.text(strings.santaHostDrawNames));
        await tester.pumpAndSettle();
        // At the largest text the sheet scrolls to its button.
        final confirm = find.text(strings.santaHostDrawNames).last;
        await tester.ensureVisible(confirm);
        await tester.pumpAndSettle();
        await tester.tap(confirm);
        await frames(tester, const Duration(seconds: 3));
        await tester.pumpAndSettle();
        expect(tester.takeException(), isNull);
        await expectReachable(
          tester,
          find.text(strings.santaHostPairsImpossible),
          tappable: false,
        );
        expectNoBrokenWords(tester);
      });

      testWidgets('Add a pair holds $at', (tester) async {
        final santa = theSwap()
          ..pairs.clear()
          ..answers[riley.id] = SantaAnswer.joined
          ..answers[casey.id] = SantaAnswer.joined;
        await pumpHostSetup(tester, santa, width: width, textScale: scale);
        await tester.ensureVisible(find.text(strings.santaHostAddPair));
        await tester.pumpAndSettle();
        await tester.tap(find.text(strings.santaHostAddPair));
        await tester.pumpAndSettle();
        await tester.tap(find.text(jordan.firstName).last);
        await tester.tap(find.text(alex.firstName).last);
        await tester.pumpAndSettle();
        expect(tester.takeException(), isNull);
        expect(find.byType(AppPersonTile), findsNWidgets(5));
        for (final words in [
          strings.santaHostPairTitle,
          strings.santaHostPairNote,
          strings.santaHostYou,
          casey.firstName,
        ]) {
          await expectReachable(tester, find.text(words), tappable: false);
        }
        await expectReachable(tester, find.text(strings.santaHostAddThisPair));
        expectNoBrokenWords(tester);
      });

      testWidgets('the Draw names sheet holds $at', (tester) async {
        await pumpHostSetup(tester, theSwap(), width: width, textScale: scale);
        await tester.ensureVisible(find.text(strings.santaHostDrawNames));
        await tester.pumpAndSettle();
        await tester.tap(find.text(strings.santaHostDrawNames));
        await tester.pumpAndSettle();
        expect(tester.takeException(), isNull);
        await expectReachable(
          tester,
          find.text(strings.santaHostDrawTitle(3)),
          tappable: false,
        );
        await expectReachable(
          tester,
          find.text(strings.santaHostDrawBody),
          tappable: false,
        );
        await expectReachable(tester, find.text(strings.santaHostDrawNotYet));
        expectNoBrokenWords(tester);
      });
    }
  }
}
