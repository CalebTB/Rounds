// AppViewSwitch (SegmentedControl README, View switch; Repeats' Days,
// Weeks, Months): one always picked, the raised thumb sliding on easePop
// in durationFast, a crossfade with Reduce Motion on, and rows once a
// label stops fitting.
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:rounds/core/theme/theme.dart';
import 'package:rounds/core/widgets/choice/choice_segment.dart';
import 'package:rounds/core/widgets/choice/choice_track.dart';
import 'package:rounds/core/widgets/widgets.dart';

import '../../support/reachable.dart';
import '../../support/real_font.dart';
import 'harness.dart';

class _Held extends StatefulWidget {
  const _Held();

  @override
  State<_Held> createState() => _HeldState();
}

class _HeldState extends State<_Held> {
  String picked = 'Weeks';

  @override
  Widget build(BuildContext context) => AppViewSwitch<String>(
    semanticLabel: 'Repeat in',
    picked: picked,
    options: const [
      AppChoiceOption(value: 'Days', label: 'Days'),
      AppChoiceOption(value: 'Weeks', label: 'Weeks'),
      AppChoiceOption(value: 'Months', label: 'Months'),
    ],
    onPicked: (next) => setState(() => picked = next),
  );
}

ChoiceTrack track(WidgetTester tester) =>
    tester.widget<ChoiceTrack>(find.byType(ChoiceTrack));

void main() {
  setUpAll(loadRoboto);

  testWidgets('the picked one sits on a raised thumb with shadow-control, '
      'its words in text, the rest text-muted', (tester) async {
    await pumpComponent(tester, const _Held());
    final shown = track(tester);
    expect(shown.pillAt, 1);
    expect(shown.pillColor, colors.raised);
    expect(shown.pillShadows, isNotEmpty);
    expect(shown.pillRadius, AppRadii.radiusXs);
    expect(inkOf(tester, 'Weeks'), colors.text);
    expect(inkOf(tester, 'Days'), colors.textMuted);
    expect(paintedIn(colors.fill), findsOneWidget);
  });

  testWidgets('a pick slides the thumb across in durationFast', (tester) async {
    await pumpComponent(tester, const _Held());
    await tester.tap(find.text('Months'));
    await tester.pump();
    await tester.pump(AppDurations.durationFast * 0.5);
    final midway = track(tester).pillAt;
    expect(midway, greaterThan(1));
    expect(midway, lessThan(2.2));
    await tester.pump(AppDurations.durationFast);
    expect(track(tester).pillAt, 2);
    await tester.pumpAndSettle();
    expect(inkOf(tester, 'Months'), colors.text);
  });

  testWidgets('with Reduce Motion on nothing slides: each option fades its '
      'own thumb', (tester) async {
    await pumpComponent(tester, const _Held(), reduceMotion: true);
    expect(track(tester).pillOpacity, 0);
    final segments = tester.widgetList<ChoiceSegment>(
      find.byType(ChoiceSegment),
    );
    expect(segments.every((segment) => segment.fills), isTrue);
    expect(segments.first.fill, colors.raised);
  });

  for (final width in [smallPhone, largePhone]) {
    for (final scale in [1.0, 2.0, 3.1]) {
      testWidgets('holds at $width wide at ${scale}x text', (tester) async {
        await pumpComponent(
          tester,
          const _Held(),
          width: width,
          textScale: scale,
        );
        expect(tester.takeException(), isNull);
        for (final label in ['Days', 'Weeks', 'Months']) {
          await expectReachable(tester, find.text(label));
        }
        expectNoBrokenWords(tester);
      });
    }
  }
}
