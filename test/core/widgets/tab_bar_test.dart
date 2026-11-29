import 'package:flutter/rendering.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:rounds/core/theme/theme.dart';
import 'package:rounds/core/widgets/tab_bar/tab_bar_tab.dart';
import 'package:rounds/core/widgets/widgets.dart';

import '../../support/real_font.dart';
import 'harness.dart';

// The shell supplies the tabs; the bar knows none of them by name.
const home = AppTabItem(
  label: 'Home',
  icon: AppIcons.tabHome,
  currentIcon: AppIcons.tabHomeCurrent,
);
const events = AppTabItem(
  label: 'Events',
  icon: AppIcons.tabEvents,
  currentIcon: AppIcons.tabEventsCurrent,
);
const crew = AppTabItem(
  label: 'Crew',
  icon: AppIcons.tabCrew,
  currentIcon: AppIcons.tabCrewCurrent,
);
const money = AppTabItem(
  label: 'Money',
  icon: AppIcons.tabMoney,
  currentIcon: AppIcons.tabMoneyCurrent,
  showDot: true,
  semanticLabel: 'Money, 1 new',
);

Widget bar(
  List<AppTabItem> items,
  int current, {
  ValueChanged<int>? onSelected,
}) => AppTabBar(
  items: items,
  currentIndex: current,
  onSelected: onSelected ?? (_) {},
);

/// A tab label's colour, which fades in its animated default style.
Color? labelInk(WidgetTester tester, String label) => tester
    .widget<KeptTween<TextStyle>>(
      find.descendant(
        of: find.ancestor(
          of: find.text(label),
          matching: find.byType(TabBarTab),
        ),
        matching: find.byWidgetPredicate((w) => w is KeptTween<TextStyle>),
      ),
    )
    .tween
    .end!
    .color;

void main() {
  testWidgets('draws the tabs it is given, in order', (tester) async {
    await pumpComponent(tester, bar([home, events, crew], 0), margins: false);
    expect(find.byType(TabBarTab), findsNWidgets(3));
    final xs = [
      'Home',
      'Events',
      'Crew',
    ].map((label) => tester.getCenter(find.text(label)).dx).toList();
    expect(xs, orderedEquals([...xs]..sort()));
    expect(find.text('Money'), findsNothing);
  });

  testWidgets('the current tab is text with its filled icon', (tester) async {
    await pumpComponent(tester, bar([home, events, crew], 1), margins: false);
    expect(labelInk(tester, 'Events'), colors.text);
    expect(labelInk(tester, 'Home'), colors.textSubtle);
    final icons = tester.widgetList<AppIcon>(find.byType(AppIcon)).toList();
    expect(icons.map((icon) => icon.icon), [
      AppIcons.tabHome,
      AppIcons.tabEventsCurrent,
      AppIcons.tabCrew,
    ]);
  });

  testWidgets('sits on surface with a fill line on top', (tester) async {
    await pumpComponent(tester, bar([home, events, crew], 0), margins: false);
    final box = tester.widget<DecoratedBox>(
      find
          .descendant(
            of: find.byType(AppTabBar),
            matching: find.byType(DecoratedBox),
          )
          .first,
    );
    final decoration = box.decoration as BoxDecoration;
    expect(decoration.color, colors.surface);
    expect((decoration.border! as Border).top.color, colors.fill);
  });

  testWidgets('tapping a tab reports its index, the current one too', (
    tester,
  ) async {
    final picked = <int>[];
    await pumpComponent(
      tester,
      bar([home, events, crew], 0, onSelected: picked.add),
      margins: false,
    );
    await tester.tap(find.text('Crew'));
    await tester.tap(find.text('Home'));
    expect(picked, [2, 0]);
  });

  testWidgets('a dot is said in words', (tester) async {
    await pumpComponent(
      tester,
      bar([home, events, crew, money], 0),
      margins: false,
    );
    expect(find.bySemanticsLabel('Money, 1 new'), findsOneWidget);
    expect(paintedIn(colors.coral), findsOneWidget);
  });

  testWidgets('each tab is at least tab-bar tall and wider than tap-min', (
    tester,
  ) async {
    await pumpComponent(
      tester,
      bar([home, events, crew, money], 0),
      width: smallPhone,
      margins: false,
    );
    final size = tester.getSize(find.byType(TabBarTab).first);
    expect(size.height, greaterThanOrEqualTo(AppSizes.tabBar));
    expect(size.width, greaterThan(AppSizes.tapMin));
  });

  testWidgets('becoming current, the icon bounces; with Reduce Motion it '
      'crossfades', (tester) async {
    // The bounce scales the icon itself (the press scales the whole tab).
    final bounce = find.byWidgetPredicate(
      (widget) => widget is ScaleTransition && widget.child is AppIcon,
    );
    await pumpComponent(tester, bar([home, events, crew], 0), margins: false);
    expect(bounce, findsNWidgets(3));
    expect(find.byType(KeptSwitcher), findsNothing);

    await pumpComponent(
      tester,
      bar([home, events, crew], 0),
      margins: false,
      reduceMotion: true,
    );
    expect(bounce, findsNothing);
    expect(find.byType(KeptSwitcher), findsNWidgets(3));
  });

  for (final width in [smallPhone, largePhone]) {
    testWidgets('nothing overflows at $width wide and the largest text', (
      tester,
    ) async {
      await pumpComponent(
        tester,
        bar([home, events, crew, money], 3),
        width: width,
        textScale: largestText,
        margins: false,
      );
      expect(tester.takeException(), isNull);
    });
  }

  group('at about 3.1x text, iPhone\'s largest (decision 28)', () {
    setUpAll(loadRoboto);

    testWidgets('each label stays one whole word on one line inside its tab, '
        'shrunk to fit, on the smallest phone', (tester) async {
      await pumpComponent(
        tester,
        bar([home, events, crew], 0),
        width: smallPhone,
        textScale: 3.1,
        margins: false,
      );
      expect(tester.takeException(), isNull);
      for (final label in ['Home', 'Events', 'Crew']) {
        final text = find.text(label);
        final paragraph = tester.renderObject<RenderParagraph>(
          find.descendant(of: text, matching: find.byType(RichText)),
        );
        expect(
          paragraph.size.width,
          greaterThanOrEqualTo(
            paragraph.getMinIntrinsicWidth(double.infinity) - 0.01,
          ),
          reason: '"$label" breaks inside a word',
        );
        // Drawn shrunk as needed, inside its own tab.
        final shown = tester.getRect(
          find.descendant(of: text, matching: find.byType(RichText)),
        );
        final tab = tester.getRect(
          find.ancestor(of: text, matching: find.byType(TabBarTab)),
        );
        expect(shown.left, greaterThanOrEqualTo(tab.left - 0.01));
        expect(shown.right, lessThanOrEqualTo(tab.right + 0.01));
        expect(shown.height, lessThan(paragraph.size.height + 0.01));
      }
    });
  });
}
