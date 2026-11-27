import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:rounds/core/theme/theme.dart';
import 'package:rounds/core/widgets/sheet/app_sheet_panel.dart';
import 'package:rounds/core/widgets/widgets.dart';

import 'harness.dart';

const actions = [
  AppSheetAction(label: 'Edit event', icon: AppIcons.more, onTap: _none),
  AppSheetAction(label: 'Share event', icon: AppIcons.share, onTap: _none),
  AppSheetAction(
    label: 'Cancel event',
    icon: AppIcons.close,
    onTap: _none,
    destructive: true,
  ),
];

void _none() {}

Widget opener() => Builder(
  builder: (context) => AppButton(
    label: 'More',
    onPressed: () => showAppSheet<void>(
      context: context,
      title: 'Friendsgiving',
      subtitle: 'Sat, Nov 28 · You’re hosting',
      builder: (_) => const AppSheetActions(actions: actions),
    ),
  ),
);

Future<void> open(
  WidgetTester tester, {
  double width = 390,
  double textScale = 1,
  bool reduceMotion = false,
}) async {
  await pumpComponent(
    tester,
    opener(),
    width: width,
    textScale: textScale,
    reduceMotion: reduceMotion,
  );
  await tester.tap(find.byType(AppButton));
  await tester.pumpAndSettle();
}

void main() {
  testWidgets('opens with its title, line and close button', (tester) async {
    await open(tester);
    expect(find.text('Friendsgiving'), findsOneWidget);
    expect(inkOf(tester, 'Sat, Nov 28 · You’re hosting'), colors.textMuted);
    expect(find.bySemanticsLabel('Close'), findsOneWidget);
    final panel = tester.widget<DecoratedBox>(
      find
          .descendant(
            of: find.byType(AppSheetPanel),
            matching: find.byType(DecoratedBox),
          )
          .first,
    );
    final decoration = panel.decoration as BoxDecoration;
    expect(decoration.color, colors.surface);
    expect(decoration.boxShadow, AppShadows.light.shadowFloat);
  });

  testWidgets('the close button closes it', (tester) async {
    await open(tester);
    await tester.tap(find.bySemanticsLabel('Close'));
    await tester.pumpAndSettle();
    expect(find.text('Friendsgiving'), findsNothing);
  });

  testWidgets('tapping the scrim closes it', (tester) async {
    await open(tester);
    await tester.tapAt(const Offset(AppSpacing.space4, AppSpacing.space4));
    await tester.pumpAndSettle();
    expect(find.text('Friendsgiving'), findsNothing);
  });

  testWidgets('a downward drag closes it', (tester) async {
    await open(tester);
    await tester.fling(
      find.text('Friendsgiving'),
      const Offset(0, AppSizes.contentMax),
      AppSizes.contentMax * 2,
    );
    await tester.pumpAndSettle();
    expect(find.text('Friendsgiving'), findsNothing);
  });

  testWidgets('it rises over durationBase', (tester) async {
    await pumpComponent(tester, opener());
    await tester.tap(find.byType(AppButton));
    await tester.pump();
    await tester.pump(AppDurations.durationBase ~/ 2);
    final halfway = tester.getTopLeft(find.byType(AppSheetPanel)).dy;
    await tester.pump(AppDurations.durationBase ~/ 2);
    final risen = tester.getTopLeft(find.byType(AppSheetPanel)).dy;
    expect(risen, lessThan(halfway));
    await tester.pumpAndSettle();
    expect(tester.getTopLeft(find.byType(AppSheetPanel)).dy, risen);
  });

  testWidgets('with Reduce Motion on it fades in place', (tester) async {
    await open(tester, reduceMotion: true);
    final panel = find.byType(AppSheetPanel);
    expect(
      find.ancestor(of: panel, matching: find.byType(FadeTransition)),
      findsWidgets,
    );
    expect(
      find.ancestor(of: panel, matching: find.byType(SlideTransition)),
      findsNothing,
    );
  });

  testWidgets('choices are outlined tiles: md outside, xs where they meet', (
    tester,
  ) async {
    await open(tester);
    BorderRadius cornersOf(String label) {
      final tile = tester.widget<DecoratedBox>(
        find
            .ancestor(of: find.text(label), matching: find.byType(DecoratedBox))
            .first,
      );
      return (tile.decoration as BoxDecoration).borderRadius! as BorderRadius;
    }

    expect(
      cornersOf('Edit event').topLeft,
      const Radius.circular(AppRadii.radiusMd),
    );
    expect(
      cornersOf('Edit event').bottomLeft,
      const Radius.circular(AppRadii.radiusXs),
    );
    expect(
      cornersOf('Cancel event').bottomLeft,
      const Radius.circular(AppRadii.radiusMd),
    );
    expect(inkOf(tester, 'Cancel event'), colors.danger);
  });

  for (final width in [smallPhone, largePhone]) {
    testWidgets('nothing overflows at $width wide and the largest text', (
      tester,
    ) async {
      await open(tester, width: width, textScale: largestText);
      expect(tester.takeException(), isNull);
    });
  }
}
