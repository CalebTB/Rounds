// Making a collage on the smallest and largest phones, up to the largest
// text (photos-2 Part B; build rule 3): nothing clipped, nothing covered,
// no word broken.
import 'package:flutter_test/flutter_test.dart';
import 'package:rounds/core/theme/collage_amounts.dart';
import 'package:rounds/features/photos/collage/collage_screen.dart';

import '../../../support/reachable.dart';
import '../../../support/real_font.dart';
import 'collage_kit.dart';

void main() {
  setUpAll(loadRoboto);

  for (final phone in [smallestPhone, everydayPhone, largestPhone]) {
    for (final scale in phoneTextScales) {
      final where = 'on the ${phone.name} at ${scale}x text';

      testWidgets('picking, laying out and sharing $where', (tester) async {
        await CollageBench.open(
          tester,
          phone: phone,
          textScale: scale,
          title: 'Friendsgiving at the lake house with everybody',
        );
        expect(tester.takeException(), isNull);
        await expectReachable(tester, cancelButton);
        for (final id in ['p1', 'p2', 'p3', 'p4', 'p5', 'p6']) {
          await tester.ensureVisible(tileOf(id));
          await tester.pumpAndSettle();
          await tester.tap(tileOf(id));
          await tester.pumpAndSettle();
          expect(numberOn(tester, id), isNotNull);
        }
        await expectReachable(
          tester,
          find.text(strings.collagePickedAll(6, 6)),
          tappable: false,
        );
        expectNoBrokenWords(tester, within: find.byType(CollageScreen));

        await next(tester);
        expect(tester.takeException(), isNull);
        final made = tester.getSize(picture);
        expect(
          made.aspectRatio,
          closeTo(CollageAmounts.width / CollageAmounts.height, .01),
        );
        expect(made.width, lessThanOrEqualTo(phone.size.width));
        await expectReachable(tester, backButton);
        for (final layout in [
          strings.collageLayoutGrid,
          strings.collageLayoutBig,
          strings.collageLayoutPrints,
        ]) {
          await expectReachable(tester, find.text(layout));
        }
        await expectReachable(tester, shareButton, whole: true);
        expectNoBrokenWords(tester, within: find.byType(CollageScreen));
        expect(tester.takeException(), isNull);
      });
    }
  }

  testWidgets('at the everyday text the collage, the layouts and Share all '
      'show at once on the smallest phone', (tester) async {
    await CollageBench.open(tester, phone: smallestPhone);
    await pick(tester, ['p1']);
    await next(tester);
    for (final layout in [
      strings.collageLayoutGrid,
      strings.collageLayoutBig,
      strings.collageLayoutPrints,
    ]) {
      expect(
        tester.getBottomLeft(find.text(layout)).dy,
        lessThan(tester.getTopLeft(shareButton).dy),
      );
      expect(find.text(layout).hitTestable(), findsOneWidget);
    }
  });
}
