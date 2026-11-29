// Words that wrap keep their widest word whole: when it is wider than the
// line, the words shrink together until it fits (OneWordFits, through
// WidestWordFits), and when it fits nothing changes. The shrink is set by
// the room alone, so a motion over it never changes the words' size.
import 'package:flutter/rendering.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:rounds/core/theme/theme.dart';
import 'package:rounds/core/widgets/widgets.dart';

import '../../support/real_font.dart';
import '../../support/reachable.dart';
import 'harness.dart';

const _name = 'Alexandria Montgomery';

RenderWidestWordFits _fits(WidgetTester tester) =>
    tester.renderObject(find.byType(WidestWordFits));

void main() {
  setUpAll(loadRoboto);

  testWidgets('words that fit are drawn at their own size', (tester) async {
    await pumpComponent(
      tester,
      const OneWordFits(_name, style: AppTextStyles.title1),
    );
    expect(_fits(tester).scale, 1);
    expectNoBrokenWords(tester);
  });

  testWidgets('a word wider than the line shrinks the words until it fits', (
    tester,
  ) async {
    await pumpComponent(
      tester,
      const OneWordFits(_name, style: AppTextStyles.title1),
      width: smallPhone,
      textScale: 3.1,
    );
    expect(tester.takeException(), isNull);
    final fits = _fits(tester);
    expect(fits.scale, inExclusiveRange(0, 1));
    final paragraph = tester.renderObject<RenderParagraph>(
      find.byType(RichText),
    );
    // Laid out as wide as its widest word, and drawn into the line.
    expect(
      fits.size.width,
      moreOrLessEquals(paragraph.size.width * fits.scale),
    );
    expect(fits.size.width, lessThanOrEqualTo(smallPhone));
    expectNoBrokenWords(tester);
  });

  testWidgets('moving it does not change its size', (tester) async {
    await pumpComponent(
      tester,
      Transform.translate(
        offset: const Offset(0, AppSpacing.space3),
        child: const OneWordFits(_name, style: AppTextStyles.title1),
      ),
      width: smallPhone,
      textScale: 3.1,
    );
    final still = _fits(tester).scale;
    await pumpComponent(
      tester,
      const OneWordFits(_name, style: AppTextStyles.title1),
      width: smallPhone,
      textScale: 3.1,
    );
    expect(_fits(tester).scale, still);
  });
}
