// The choice on the small and the large phone at 1x, 2x and 3.1x
// (decision 28): side by side while every answer fits its third, stacked
// as the rows of a list once one doesn't (SegmentedControl README, "If
// labels stop fitting at a large text size, stack the options as rows of a
// list instead of shrinking the text"), and never a word broken or a label
// cut.
import 'package:flutter/rendering.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:rounds/core/theme/theme.dart';
import 'package:rounds/core/widgets/choice/choice_track.dart';
import 'package:rounds/core/widgets/widgets.dart';

import '../../support/app_harness.dart' show phoneTextScales;
import '../../support/reachable.dart';
import '../../support/real_font.dart';
import 'choice_support.dart';
import 'harness.dart';

/// Checks every answer shows whole inside the track, at least its
/// segment's height, and the plum sits under [picked].
void expectHolds(WidgetTester tester, {required String picked}) {
  expect(tester.takeException(), isNull);
  final track = tester.getRect(find.byType(ChoiceTrack));
  expect(track.height, greaterThanOrEqualTo(AppSizes.tapMin));
  for (final option in rsvpOptions) {
    final segment = tester.getRect(segmentOf(option.label));
    expect(
      segment.height,
      greaterThanOrEqualTo(ComponentAmounts.choiceSegmentMin),
    );
    expect(
      track.inflate(0.01).contains(segment.topLeft) &&
          track.inflate(0.01).contains(segment.bottomRight),
      isTrue,
      reason: '${option.label} runs out of the track: $segment in $track',
    );
    final words = tester.getRect(find.text(option.label));
    expect(
      segment.inflate(0.01).contains(words.topLeft) &&
          segment.inflate(0.01).contains(words.bottomRight),
      isTrue,
      reason: '"${option.label}" runs out of its segment',
    );
    final paragraph = tester.renderObject<RenderParagraph>(
      find.descendant(
        of: find.text(option.label),
        matching: find.byType(RichText),
        matchRoot: true,
      ),
    );
    expect(paragraph.didExceedMaxLines, isFalse);
  }
  final origin = track.topLeft;
  expect(
    find.byType(ChoiceTrack),
    paints..rrect(
      color: tester.widget<ChoiceTrack>(find.byType(ChoiceTrack)).pillColor,
      rrect: RRect.fromRectAndRadius(
        tester.getRect(segmentOf(picked)).shift(-origin),
        const Radius.circular(AppRadii.radiusSm),
      ),
    ),
  );
  expectNoBrokenWords(tester);
}

void main() {
  setUpAll(loadRoboto);

  for (final width in [smallPhone, largePhone]) {
    for (final scale in phoneTextScales) {
      for (final bold in [false, true]) {
        final bolded = bold ? ' with Bold Text' : '';
        testWidgets('it holds at $width wide and ${scale}x text$bolded', (
          tester,
        ) async {
          await pumpComponent(
            tester,
            const AnswerHost(start: Answer.maybe),
            width: width,
            textScale: scale,
            boldText: bold,
          );
          expectHolds(tester, picked: 'Maybe');
          final track = tester.getRect(find.byType(ChoiceTrack));
          final segments = [
            for (final option in rsvpOptions)
              tester.getRect(segmentOf(option.label)),
          ];
          if (trackRender(tester).stacked) {
            // Rows of a list: each the track's full width, one under the
            // next.
            for (final segment in segments) {
              expect(
                segment.width,
                closeTo(track.width - 2 * AppSpacing.space1, 0.01),
              );
            }
            expect(segments[1].top, greaterThan(segments[0].bottom));
          } else {
            // One strip in equal thirds.
            for (final segment in segments) {
              expect(segment.width, closeTo(segments.first.width, 0.01));
            }
            expect(segments[1].top, segments[0].top);
          }
        });
      }
    }
  }

  testWidgets('on the small phone the answers sit side by side at 1x', (
    tester,
  ) async {
    await pumpComponent(tester, const AnswerHost(), width: smallPhone);
    expect(trackRender(tester).stacked, isFalse);
  });

  for (final width in [smallPhone, largePhone]) {
    testWidgets('at 3.1x on $width wide "Can’t go" won\'t fit a third: the '
        'answers stack', (tester) async {
      await pumpComponent(
        tester,
        const AnswerHost(),
        width: width,
        textScale: 3.1,
      );
      expect(trackRender(tester).stacked, isTrue);
      // The text keeps its size: it never shrinks to fit.
      expect(
        tester.getSize(find.text('Going')).height,
        closeTo(
          AppTextStyles.calloutStrong.fontSize! *
              AppTextStyles.calloutStrong.height! *
              3.1,
          0.01,
        ),
      );
    });
  }

  testWidgets('stacked, a changed answer slides the plum down to its row', (
    tester,
  ) async {
    final key = GlobalKey<AnswerHostState>();
    await pumpComponent(
      tester,
      AnswerHost(key: key, start: Answer.going),
      width: smallPhone,
      textScale: 3.1,
    );
    await tester.tap(find.text('Can’t go'));
    await tester.pump();
    await tester.pump(AppDurations.durationFast ~/ 2);
    expect(trackOf(tester).pillAt, greaterThan(0));
    await tester.pumpAndSettle();
    expect(key.currentState!.picks, [Answer.cantGo]);
    expectHolds(tester, picked: 'Can’t go');
  });

  for (final count in [2, 4]) {
    testWidgets('$count options share the width equally', (tester) async {
      final options = [
        for (var i = 0; i < count; i++)
          AppChoiceOption(value: i, label: ['Can', 'Can’t', 'Yes', 'No'][i]),
      ];
      await pumpComponent(
        tester,
        AppChoice<int>(
          options: options,
          picked: null,
          onPicked: (_) {},
          semanticLabel: 'Your vote',
        ),
        width: smallPhone,
      );
      final widths = {
        for (final option in options)
          tester.getSize(segmentOf(option.label)).width,
      };
      expect(widths, hasLength(1));
      expect(trackRender(tester).stacked, isFalse);
    });
  }
}
