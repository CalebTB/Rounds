// The match card, hidden and revealed, and the drawing ring on the small
// and the large phone at 1x, 2x and 3.1x (decision 28): every line whole
// and on screen, the card the full width, the revealed face as tall as
// its words, and never a word broken.
import 'package:flutter_test/flutter_test.dart';
import 'package:rounds/core/theme/theme.dart';
import 'package:rounds/core/widgets/widgets.dart';
import 'package:rounds/features/santa/widgets/drawing_ring.dart';
import 'package:rounds/features/santa/widgets/match_card_controller.dart';
import 'package:rounds/features/santa/widgets/match_flip_box.dart';

import '../../core/widgets/harness.dart';
import '../../support/app_harness.dart'
    show largestTextScale, phoneTextScales, strings;
import '../../support/reachable.dart';
import '../../support/real_font.dart';
import 'santa_widgets_kit.dart';

const AvatarPerson longName = (
  name: 'Alexandria Montgomery',
  color: AvatarColor.lavender,
  photo: null,
);

void main() {
  setUpAll(loadRoboto);

  for (final width in [smallPhone, largePhone]) {
    for (final scale in phoneTextScales) {
      final at = 'at $width wide and ${scale}x text';

      testWidgets('the hidden match card holds $at', (tester) async {
        await pumpComponent(
          tester,
          matchCard(),
          width: width,
          textScale: scale,
        );
        expect(tester.takeException(), isNull);
        final card = tester.getRect(find.byType(MatchFlipBox));
        expect(card.width, closeTo(width - 2 * AppSpacing.space4, 0.01));
        for (final words in [
          strings.santaMatchEyebrow.toUpperCase(),
          strings.santaMatchTapToReveal,
          strings.santaMatchOnlyYou,
        ]) {
          await expectReachable(tester, find.text(words), tappable: false);
          final line = tester.getRect(find.text(words));
          expect(card.inflate(0.01).contains(line.topLeft), isTrue);
          expect(card.inflate(0.01).contains(line.bottomRight), isTrue);
        }
        expectNoBrokenWords(tester);
      });

      testWidgets('the revealed match card holds $at', (tester) async {
        final controller = MatchCardController();
        addTearDown(controller.dispose);
        await pumpComponent(
          tester,
          matchCard(controller: controller, match: longName),
          width: width,
          textScale: scale,
        );
        controller.reveal();
        await tester.pumpAndSettle();
        expect(tester.takeException(), isNull);
        final card = tester.getRect(find.byType(MatchFlipBox));
        for (final words in [
          strings.santaMatchYouGot.toUpperCase(),
          longName.name,
          strings.santaMatchKeepSecret,
          strings.santaMatchHide,
        ]) {
          await expectReachable(tester, find.text(words), tappable: false);
          final line = tester.getRect(find.text(words));
          expect(card.inflate(0.01).contains(line.topLeft), isTrue);
          expect(card.inflate(0.01).contains(line.bottomRight), isTrue);
        }
        expect(
          tester.getSize(find.text(strings.santaMatchHide)).height,
          lessThan(card.height),
        );
        // "Alexandria" in title-1 is wider than the whole card at 2x on
        // the small phone and at 3.1x on either: no layout keeps it whole.
        final tooWide =
            scale == largestTextScale || width == smallPhone && scale >= 2;
        expectNoBrokenWords(tester, widerThanBox: {if (tooWide) longName.name});
      });

      testWidgets('the drawing ring holds $at', (tester) async {
        await pumpComponent(
          tester,
          const DrawHost(),
          width: width,
          textScale: scale,
        );
        await tester.pump(AppDurations.durationSlow * 2);
        expect(tester.takeException(), isNull);
        final ring = tester.getRect(find.byType(DrawingRing));
        expect(ring.width, lessThanOrEqualTo(width));
        // The ring never settles while it turns, so the words are checked
        // in place rather than scrolled to.
        final words = tester.getRect(find.text(strings.santaDrawingNames));
        expect(words.left, greaterThanOrEqualTo(0));
        expect(words.right, lessThanOrEqualTo(width));
        expect(words.top, greaterThan(ring.bottom));
        expectNoBrokenWords(tester);
      });
    }
  }
}
