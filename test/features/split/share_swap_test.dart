// Motion 31 · Splitting the cost, on one share: an amount is swapped,
// never counted up: the old words fade out, then the new ones fade in,
// after the tile's stagger; words where there were none rise in; with
// Reduce Motion on, one fast crossfade with no wait.
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:rounds/core/theme/theme.dart';
import 'package:rounds/features/split/share_swap.dart';

import '../../core/widgets/harness.dart';

/// A share that says [text]; [say] changes it.
late void Function(String text) say;

Future<void> pumpShare(
  WidgetTester tester, {
  String text = r'$15.00',
  int order = 0,
  bool reduceMotion = false,
}) async {
  var shown = text;
  await pumpComponent(
    tester,
    reduceMotion: reduceMotion,
    StatefulBuilder(
      builder: (context, setState) {
        say = (next) => setState(() => shown = next);
        return ShareSwap(
          text: shown,
          order: order,
          style: AppTextStyles.footnote,
        );
      },
    ),
  );
}

/// How much of [text] shows: its opacity, or 0 when it isn't there.
double shown(WidgetTester tester, String text) {
  final found = find.text(text);
  if (found.evaluate().isEmpty) return 0;
  final opacity = find.ancestor(of: found, matching: find.byType(Opacity));
  return tester.widget<Opacity>(opacity.first).opacity;
}

void main() {
  testWidgets('the old amount fades out, then the new one fades in, after '
      'the tile\'s stagger; nothing in between is ever shown', (tester) async {
    await pumpShare(tester, order: 2);
    expect(shown(tester, r'$15.00'), 1);

    say(r'$17.14');
    await tester.pump();
    final wait = AppDurations.durationStagger * 2;
    await tester.pump(wait);
    expect(shown(tester, r'$15.00'), 1);
    expect(shown(tester, r'$17.14'), 0);

    await tester.pump(AppDurations.durationFast);
    expect(shown(tester, r'$15.00'), 0);
    expect(shown(tester, r'$17.14'), 0);

    await tester.pump(AppDurations.durationFast ~/ 2);
    expect(shown(tester, r'$17.14'), inExclusiveRange(0, 1));
    expect(find.textContaining(r'$16'), findsNothing);

    await tester.pumpAndSettle();
    expect(shown(tester, r'$17.14'), 1);
    expect(find.text(r'$15.00'), findsNothing);
  });

  testWidgets('words where there were none rise into place', (tester) async {
    await pumpShare(tester, text: '');
    final rest = tester.getTopLeft(find.byType(ShareSwap));

    say(r'$15.00');
    await tester.pump();
    await tester.pump(AppDurations.durationBase ~/ 4);
    expect(
      tester.getTopLeft(find.text(r'$15.00')).dy,
      greaterThan(rest.dy),
    );

    await tester.pumpAndSettle();
    expect(tester.getTopLeft(find.text(r'$15.00')).dy, rest.dy);
    expect(shown(tester, r'$15.00'), 1);
  });

  testWidgets('with Reduce Motion on it is one fast crossfade, with no '
      'wait', (tester) async {
    await pumpShare(tester, order: 5, reduceMotion: true);

    say(r'$17.14');
    await tester.pump();
    await tester.pump(AppDurations.durationFast ~/ 2);
    expect(shown(tester, r'$15.00'), inExclusiveRange(0, 1));
    expect(shown(tester, r'$17.14'), inExclusiveRange(0, 1));

    await tester.pump(AppDurations.durationFast ~/ 2);
    expect(shown(tester, r'$17.14'), 1);
    expect(find.text(r'$15.00'), findsNothing);
  });
}
