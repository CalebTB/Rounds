// The check before a picked answer, where a choice draws one: Secret
// Santa's "Are you in?" (MvpSantaIn, MvpSantaEvent and MvpSantaInEdit, a
// 14px check `space-1` before the words, in their ink). It rises in with
// the plum as Motion 5's counts tick (TickIn), fades with Reduce Motion
// on, never changes the words' size, and never changes whether the
// answers sit side by side or stack, whichever is picked. The RSVP's
// choice draws none (MvpEvent).
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:rounds/core/theme/theme.dart';
import 'package:rounds/core/widgets/choice/choice_tick_label.dart';
import 'package:rounds/core/widgets/widgets.dart';

import '../../support/app_harness.dart' show phoneTextScales;
import '../../support/reachable.dart';
import '../../support/real_font.dart';
import 'choice_support.dart';
import 'harness.dart';

enum _In { joined, out }

const _inLabel = 'I’m in';
const _outLabel = 'Not this year';

/// "Are you in?" as the Santa card hands it to the choice, owning the
/// answer.
class _AskHost extends StatefulWidget {
  const _AskHost({super.key, this.start});

  final _In? start;

  @override
  State<_AskHost> createState() => _AskHostState();
}

class _AskHostState extends State<_AskHost> {
  late _In? answer = widget.start;

  void set(_In? value) => setState(() => answer = value);

  @override
  Widget build(BuildContext context) => AppChoice<_In>(
    semanticLabel: 'Are you in?',
    inCard: true,
    ticks: true,
    picked: answer,
    options: const [
      AppChoiceOption(value: _In.joined, label: _inLabel),
      AppChoiceOption(value: _In.out, label: _outLabel),
    ],
    onPicked: set,
  );
}

final _askKey = GlobalKey<_AskHostState>();

Finder _checkIn(String label) => find.descendant(
  of: segmentOf(label),
  matching: find.byWidgetPredicate(
    (widget) => widget is AppIcon && widget.icon == AppIcons.check,
  ),
);

/// How far the check in [label]'s segment is moved down from its place.
double _riseOf(WidgetTester tester, String label) => tester
    .widgetList<Transform>(
      find.ancestor(of: _checkIn(label), matching: find.byType(Transform)),
    )
    .map((t) => t.transform.getTranslation().y)
    .fold(0, (sum, y) => sum + y);

void main() {
  setUpAll(loadRoboto);

  testWidgets('nothing picked, no option has a check', (tester) async {
    await pumpComponent(tester, _AskHost(key: _askKey));
    expect(_checkIn(_inLabel), findsNothing);
    expect(_checkIn(_outLabel), findsNothing);
  });

  testWidgets('the picked answer has a 14px check in on-plum, space-1 '
      'before its words, the two centred in the segment', (tester) async {
    await pumpComponent(tester, _AskHost(key: _askKey, start: _In.joined));
    expect(_checkIn(_inLabel), findsOneWidget);
    expect(_checkIn(_outLabel), findsNothing);
    final icon = tester.widget<AppIcon>(_checkIn(_inLabel));
    expect(icon.size, ComponentAmounts.choiceTickIcon);
    expect(icon.color, colors.onPlum);
    final check = tester.getRect(_checkIn(_inLabel));
    final words = tester.getRect(find.text(_inLabel));
    expect(words.left - check.right, closeTo(AppSpacing.space1, 0.01));
    expect(check.center.dy, closeTo(words.center.dy, 0.5));
    final segment = tester.getRect(segmentOf(_inLabel));
    final together = check.expandToInclude(words);
    expect(together.center.dx, closeTo(segment.center.dx, 0.5));
    // The words unpicked are centred alone.
    expect(
      tester.getRect(find.text(_outLabel)).center.dx,
      closeTo(tester.getRect(segmentOf(_outLabel)).center.dx, 0.5),
    );
  });

  testWidgets('a pick: the check rises space-1 into place in durationFast '
      'and the words keep their size', (tester) async {
    await pumpComponent(tester, _AskHost(key: _askKey));
    final height = tester.getSize(find.text(_outLabel)).height;
    await tester.tap(find.text(_outLabel));
    await tester.pump();
    expect(_riseOf(tester, _outLabel), closeTo(AppSpacing.space1, 0.01));
    await tester.pump(AppDurations.durationFast ~/ 2);
    expect(_riseOf(tester, _outLabel), inExclusiveRange(0, AppSpacing.space1));
    expect(paintedOpacity(tester, _checkIn(_outLabel)), inExclusiveRange(0, 1));
    expect(tester.getSize(find.text(_outLabel)).height, height);
    await tester.pumpAndSettle();
    expect(_riseOf(tester, _outLabel), 0);
    expect(paintedOpacity(tester, _checkIn(_outLabel)), 1);
    expect(tester.getSize(find.text(_outLabel)).height, height);

    // A changed answer: the old check goes at once, the new one rises.
    await tester.tap(find.text(_inLabel));
    await tester.pump();
    expect(_checkIn(_outLabel), findsNothing);
    expect(_checkIn(_inLabel), findsOneWidget);
    await tester.pumpAndSettle();
    expect(paintedOpacity(tester, _checkIn(_inLabel)), 1);
  });

  testWidgets('with Reduce Motion on the check fades in where it stands', (
    tester,
  ) async {
    await pumpComponent(tester, _AskHost(key: _askKey), reduceMotion: true);
    await tester.tap(find.text(_inLabel));
    await tester.pump();
    await tester.pump(AppDurations.durationFast ~/ 2);
    expect(_riseOf(tester, _inLabel), 0);
    expect(paintedOpacity(tester, _checkIn(_inLabel)), inExclusiveRange(0, 1));
    await tester.pumpAndSettle();
    expect(paintedOpacity(tester, _checkIn(_inLabel)), 1);
  });

  testWidgets('the RSVP draws no check by its answer', (tester) async {
    await pumpComponent(tester, const AnswerHost(start: Answer.going));
    expect(find.byType(ChoiceTickLabel), findsNothing);
    expect(
      find.byWidgetPredicate(
        (widget) => widget is AppIcon && widget.icon == AppIcons.check,
      ),
      findsNothing,
    );
  });

  for (final width in [smallPhone, largePhone]) {
    for (final scale in phoneTextScales) {
      testWidgets('at $width wide and ${scale}x text it holds, and lays out '
          'the same whichever is picked', (tester) async {
        await pumpComponent(
          tester,
          _AskHost(key: _askKey),
          width: width,
          textScale: scale,
        );
        final stacked = <bool>{};
        for (final pick in [null, _In.joined, _In.out]) {
          _askKey.currentState!.set(pick);
          await tester.pumpAndSettle();
          expect(tester.takeException(), isNull);
          stacked.add(trackRender(tester).stacked);
          for (final label in [_inLabel, _outLabel]) {
            final segment = tester.getRect(segmentOf(label));
            final words = tester.getRect(find.text(label));
            expect(segment.inflate(0.01).contains(words.topLeft), isTrue);
            expect(segment.inflate(0.01).contains(words.bottomRight), isTrue);
            if (_checkIn(label).evaluate().isNotEmpty) {
              final check = tester.getRect(_checkIn(label));
              expect(segment.inflate(0.01).contains(check.topLeft), isTrue);
              expect(segment.inflate(0.01).contains(check.bottomRight), isTrue);
            }
          }
          expectNoBrokenWords(tester);
        }
        expect(stacked, hasLength(1), reason: 'a pick moved the answers');
      });
    }
  }
}
