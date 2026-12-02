// UnfoldingList and HeldUnfold: rows that land unfold, rows that go fold
// away and are dropped, nothing moves on the first build, and Reduce
// Motion gets the fast crossfade (Motions 6, 15 and 16; Sprint 10).
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:rounds/core/theme/theme.dart';
import 'package:rounds/core/widgets/widgets.dart';

import '../harness.dart';

Widget rows(List<String> names) => AppListGroup(
  children: [
    UnfoldingList(
      children: [
        for (final name in names) AppListRow(key: ValueKey(name), title: name),
      ],
    ),
  ],
);

/// How much of [name]'s row is let out, 0 to 1.
double roomOf(WidgetTester tester, String name) => tester
    .widgetList<Align>(
      find.ancestor(of: find.text(name), matching: find.byType(Align)),
    )
    .firstWhere((align) => align.heightFactor != null)
    .heightFactor!;

/// Pumps a frame at a time until [name]'s row has started to open: it
/// opens a frame after the change.
Future<void> untilShown(WidgetTester tester, String name) async {
  for (var i = 0; i < 20 && find.text(name).evaluate().isEmpty; i++) {
    await tester.pump(AppDurations.durationStagger ~/ 4);
  }
  expect(find.text(name), findsOneWidget);
}

void main() {
  testWidgets('on the first build every row is simply there', (tester) async {
    await pumpComponent(tester, rows(['Jordan', 'Alex']));
    expect(roomOf(tester, 'Jordan'), 1);
    expect(roomOf(tester, 'Alex'), 1);
  });

  testWidgets('a row that lands unfolds under the one above it', (
    tester,
  ) async {
    await pumpComponent(tester, rows(['Jordan', 'Alex']));
    await pumpComponent(tester, rows(['Jordan', 'Riley', 'Alex']));
    await untilShown(tester, 'Riley');
    await tester.pump(AppDurations.durationFast);
    expect(roomOf(tester, 'Riley'), inExclusiveRange(0, 1));
    await tester.pumpAndSettle();
    expect(roomOf(tester, 'Riley'), 1);
    final order = [
      for (final row in tester.widgetList<AppListRow>(find.byType(AppListRow)))
        row.title,
    ];
    expect(order, ['Jordan', 'Riley', 'Alex']);
  });

  testWidgets('a row that goes folds away in its place, then is dropped', (
    tester,
  ) async {
    await pumpComponent(tester, rows(['Jordan', 'Riley', 'Alex']));
    await pumpComponent(tester, rows(['Jordan', 'Alex']));
    await tester.pump(AppDurations.durationFast);
    expect(find.text('Riley'), findsOneWidget);
    expect(roomOf(tester, 'Riley'), inExclusiveRange(0, 1));
    await tester.pumpAndSettle();
    expect(find.text('Riley'), findsNothing);
  });

  testWidgets('with Reduce Motion on a landing row takes its room at once '
      'and fades in', (tester) async {
    await pumpComponent(tester, rows(['Jordan']), reduceMotion: true);
    await pumpComponent(tester, rows(['Jordan', 'Alex']), reduceMotion: true);
    await untilShown(tester, 'Alex');
    await tester.pump(AppDurations.durationFast ~/ 4);
    expect(roomOf(tester, 'Alex'), 1);
    final fade = tester
        .widgetList<Opacity>(
          find.ancestor(of: find.text('Alex'), matching: find.byType(Opacity)),
        )
        .first;
    expect(fade.opacity, inExclusiveRange(0, 1));
    await tester.pumpAndSettle();
  });

  testWidgets('with Reduce Motion on rows landing together come in at once, '
      'with no stagger', (tester) async {
    await pumpComponent(tester, rows(['Jordan']), reduceMotion: true);
    await pumpComponent(
      tester,
      rows(['Jordan', 'Riley', 'Alex', 'Sam']),
      reduceMotion: true,
    );
    await tester.pump();
    double fadeOf(String name) => tester
        .widgetList<Opacity>(
          find.ancestor(of: find.text(name), matching: find.byType(Opacity)),
        )
        .first
        .opacity;
    // The fade starts a frame after the rows open.
    await tester.pump(AppDurations.durationFast ~/ 4);
    await tester.pump(AppDurations.durationFast ~/ 4);
    expect(fadeOf('Riley'), fadeOf('Sam'));
    expect(fadeOf('Sam'), inExclusiveRange(0, 1));
    await tester.pumpAndSettle();
  });

  testWidgets('HeldUnfold folds away with what it last showed', (tester) async {
    Widget held({required bool open, required String words}) =>
        HeldUnfold(open: open, child: Text(words));
    await pumpComponent(tester, held(open: true, words: 'You owe'));
    await pumpComponent(tester, held(open: false, words: 'Nothing'));
    await tester.pump(AppDurations.durationFast ~/ 2);
    expect(find.text('You owe'), findsOneWidget);
    expect(find.text('Nothing'), findsNothing);
    await tester.pumpAndSettle();
    expect(find.text('You owe'), findsNothing);
  });
}
