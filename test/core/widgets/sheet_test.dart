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

  testWidgets('choices are rows in one bordered group, split by hairlines', (
    tester,
  ) async {
    await open(tester);
    final list = find.byType(AppMenuList);
    final group = tester.widget<Container>(
      find.descendant(of: list, matching: find.byType(Container)).first,
    );
    final edge = group.decoration! as BoxDecoration;
    expect(edge.border, Border.all(color: colors.fill, width: Hairlines.ring));
    expect(edge.borderRadius, BorderRadius.circular(AppRadii.radiusMd));
    expect(edge.color, isNull);
    expect(edge.boxShadow, isNull);

    // No choice is a filled box of its own, and no icon sits on one.
    final filled = find.descendant(
      of: list,
      matching: find.byWidgetPredicate(
        (widget) =>
            widget is DecoratedBox &&
            widget.decoration is BoxDecoration &&
            (widget.decoration as BoxDecoration).color != null,
      ),
    );
    expect(filled, findsNothing);

    // A line above every choice but the first.
    final lines = tester.widgetList<Divider>(
      find.descendant(of: list, matching: find.byType(Divider)),
    );
    expect(lines, hasLength(actions.length - 1));
    expect(lines.map((line) => line.color).toSet(), {colors.border});

    AppIcon iconOf(String label) => tester.widget<AppIcon>(
      find.descendant(
        of: find.ancestor(
          of: find.text(label),
          matching: find.byType(AppMenuRow),
        ),
        matching: find.byType(AppIcon),
      ),
    );
    expect(iconOf('Edit event').color, colors.textMuted);
    expect(iconOf('Edit event').size, MenuAmounts.icon);
    expect(inkOf(tester, 'Edit event'), colors.text);
    expect(
      tester.widget<Text>(find.text('Edit event')).style?.fontWeight,
      AppTextStyles.body.fontWeight,
    );
    expect(
      tester.widget<AppMenuRow>(find.byType(AppMenuRow).last).title,
      'Cancel event',
    );
    expect(iconOf('Cancel event').color, colors.danger);
    expect(inkOf(tester, 'Cancel event'), colors.danger);
  });

  testWidgets('a choice is a button a screen reader hears by its words', (
    tester,
  ) async {
    final handle = tester.ensureSemantics();
    var edits = 0;
    await pumpComponent(
      tester,
      AppSheetActions(
        actions: [
          AppSheetAction(
            label: 'Edit event',
            detail: 'Change the day or the place',
            icon: AppIcons.more,
            onTap: () => edits++,
          ),
        ],
      ),
    );
    expect(
      tester.getSemantics(find.byType(Pressable)),
      matchesSemantics(
        label: 'Edit event\nChange the day or the place',
        isButton: true,
        hasEnabledState: true,
        isEnabled: true,
        hasTapAction: true,
      ),
    );
    // A menu's label keeps its weight over a second line.
    expect(
      tester.widget<Text>(find.text('Edit event')).style?.fontWeight,
      AppTextStyles.body.fontWeight,
    );
    await tester.tap(find.text('Change the day or the place'));
    await tester.pumpAndSettle();
    expect(edits, 1);
    handle.dispose();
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
