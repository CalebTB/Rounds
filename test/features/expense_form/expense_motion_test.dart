// Motion 16 · Add an expense, the form's side: a person tapped out empties
// and its tick fades (Fade, durationFast); the share rolls to the new split
// (Settle, durationFast). With Reduce Motion on nothing moves or scales:
// the tile still only fades, and the share crossfades in place.
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:rounds/core/theme/theme.dart';
import 'package:rounds/core/widgets/widgets.dart';
import 'package:rounds/features/expense_form/split_person.dart';
import 'package:rounds/features/expense_form/split_tile.dart';

import '../../core/widgets/harness.dart';
import '../../support/reachable.dart';

const jordan = SplitPerson(id: 'j', name: 'Jordan', color: AvatarColor.plum);

/// A split tile that taps in and out, and a share line under it that says
/// how many are in.
class _Tapped extends StatefulWidget {
  const _Tapped();

  @override
  State<_Tapped> createState() => _TappedState();
}

class _TappedState extends State<_Tapped> {
  bool _in = true;

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        SplitTile(
          person: jordan,
          label: jordan.name,
          picked: _in,
          onTap: () => setState(() => _in = !_in),
        ),
        TickIn(value: _in, child: Text(_in ? 'In' : 'Out')),
      ],
    );
  }
}

/// How bright the tick is drawn on the tile.
double tickOpacity(WidgetTester tester) => paintedOpacity(
  tester,
  find.descendant(of: find.byType(SplitTile), matching: find.byType(AppIcon)),
);

/// Any scale or offset on the way to [finder], other than none.
bool moved(WidgetTester tester, Finder finder) => tester
    .widgetList<Transform>(
      find.ancestor(of: finder, matching: find.byType(Transform)),
    )
    .any((transform) => !transform.transform.isIdentity());

void main() {
  testWidgets('tapped out, the tick fades over durationFast and the tile '
      'keeps its size', (tester) async {
    await pumpComponent(tester, const _Tapped());
    final size = tester.getSize(find.byType(SplitTile));
    expect(tickOpacity(tester), 1);

    await tester.tap(find.byType(SplitTile));
    await tester.pump();
    await tester.pump(AppDurations.durationFast * 0.5);
    final midway = tickOpacity(tester);
    expect(midway, greaterThan(0));
    expect(midway, lessThan(1));
    expect(tester.getSize(find.byType(SplitTile)), size);

    await tester.pumpAndSettle();
    expect(tickOpacity(tester), 0);
    expect(tester.getSize(find.byType(SplitTile)), size);
  });

  testWidgets('the share rises into place as it changes', (tester) async {
    await pumpComponent(tester, const _Tapped());
    await tester.tap(find.byType(SplitTile));
    await tester.pump();
    await tester.pump(AppDurations.durationFast * 0.5);
    expect(moved(tester, find.text('Out')), isTrue);
    await tester.pumpAndSettle();
    expect(moved(tester, find.text('Out')), isFalse);
  });

  testWidgets('with Reduce Motion on the tile only fades and nothing moves '
      'or scales: the share crossfades in place', (tester) async {
    await pumpComponent(tester, const _Tapped(), reduceMotion: true);
    final size = tester.getSize(find.byType(SplitTile));

    final press = await tester.startGesture(
      tester.getCenter(find.byType(SplitTile)),
    );
    await tester.pump(AppDurations.durationPress);
    expect(moved(tester, find.text('Jordan')), isFalse);
    await press.up();
    await tester.pump();
    await tester.pump(AppDurations.durationFast * 0.5);
    final midway = tickOpacity(tester);
    expect(midway, greaterThan(0));
    expect(midway, lessThan(1));
    expect(moved(tester, find.text('Out')), isFalse);
    expect(moved(tester, find.text('Jordan')), isFalse);
    expect(tester.getSize(find.byType(SplitTile)), size);

    await tester.pumpAndSettle();
    expect(tickOpacity(tester), 0);
  });
}
