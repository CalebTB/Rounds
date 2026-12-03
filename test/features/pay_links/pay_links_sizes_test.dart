// Pay links holds on the smallest and the largest phone at the default,
// twice and the largest text, empty and with each field at
// pay_link_max_length: nothing is cut short, no word is broken, and Skip
// and Continue can always be reached.
import 'package:flutter_test/flutter_test.dart';
import 'package:rounds/core/widgets/widgets.dart';

import '../../support/app_harness.dart';
import '../../support/reachable.dart';
import '../../support/real_font.dart';
import 'pay_links_kit.dart';

void main() {
  setUpAll(loadRoboto);

  for (final phone in [smallestPhone, largestPhone]) {
    for (final scale in phoneTextScales) {
      final where = 'on the ${phone.name} at ${scale}x text';

      testWidgets('empty: every part is reachable $where', (tester) async {
        final world = PayLinksWorld();
        await world.open(tester, phone: phone, textScale: scale);

        expect(tester.takeException(), isNull);
        await expectReachable(tester, find.byType(StepDots), tappable: false);
        await expectReachable(tester, skip);
        await expectReachable(
          tester,
          find.text(strings.payLinksTitle),
          tappable: false,
        );
        for (final label in [
          strings.payLinksVenmo,
          strings.payLinksCashApp,
          strings.payLinksZelle,
        ]) {
          await expectReachable(tester, fieldOf(label), tappable: false);
        }
        await expectReachable(
          tester,
          find.text(strings.payLinksWhoSees),
          tappable: false,
        );
        await expectReachable(tester, continueButton, whole: true);
        expectNoBrokenWords(tester);
      });

      testWidgets('each field full $where', (tester) async {
        final world = PayLinksWorld();
        await world.open(tester, phone: phone, textScale: scale);
        await tester.enterText(fieldOf(strings.payLinksVenmo), 'v' * 100);
        await tester.enterText(fieldOf(strings.payLinksCashApp), 'c' * 100);
        await tester.enterText(fieldOf(strings.payLinksZelle), 'z' * 100);
        await tester.pumpAndSettle();

        expect(tester.takeException(), isNull);
        await expectReachable(tester, continueButton, whole: true);
        // A link scrolls sideways in its one-line field, as every typed
        // value does; the rest of the screen keeps its words whole.
        expectNoBrokenWords(tester);
      });
    }
  }
}
