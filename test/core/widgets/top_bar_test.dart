import 'package:flutter/rendering.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:rounds/core/config/app_config.dart';
import 'package:rounds/core/theme/theme.dart';
import 'package:rounds/core/widgets/widgets.dart';

import '../../support/real_font.dart';
import 'harness.dart';

Widget iconButton(AppIcons icon, String label) =>
    AppIconButton(icon: icon, semanticLabel: label, onPressed: () {});

final homeBar = AppTopBar.home(
  actions: [
    AppIconButton(
      icon: AppIcons.bell,
      semanticLabel: 'Notifications, 3 new',
      showDot: true,
      onPressed: () {},
    ),
    iconButton(AppIcons.plus, 'New event'),
    AppAvatar(
      name: 'Caleb',
      color: AvatarColor.plum,
      size: AvatarSize.topBar,
      onTap: () {},
    ),
  ],
);

final tabRootBar = AppTopBar.tabRoot(
  title: 'Events',
  actions: [iconButton(AppIcons.plus, 'New event')],
);

AppTopBar pushedBar(String parent) => AppTopBar.pushed(
  parentTitle: parent,
  onBack: () {},
  actions: [
    iconButton(AppIcons.share, 'Share event'),
    iconButton(AppIcons.more, 'More options'),
  ],
);

final formBar = AppTopBar.form(
  title: 'New event',
  onCancel: () {},
  actionLabel: 'Save',
  onAction: null,
);

void main() {
  testWidgets('Home shows the mark and the wordmark from the app config', (
    tester,
  ) async {
    await pumpComponent(tester, homeBar, margins: false);
    expect(find.text(AppConfig.wordmark), findsOneWidget);
    expect(find.bySemanticsLabel(AppConfig.appName), findsOneWidget);
    expect(find.byType(CirclesMark), findsOneWidget);
    expect(paintedIn(colors.coral), findsOneWidget);
  });

  testWidgets('a tab root has its large title in the bar', (tester) async {
    await pumpComponent(tester, tabRootBar, margins: false);
    final title = tester.widget<Text>(find.text('Events'));
    expect(title.style!.fontSize, AppTextStyles.largeTitle.fontSize);
  });

  testWidgets('with the group selector, a tab root keeps its buttons on the '
      'selector\'s row, where Home has them, and its title under both', (
    tester,
  ) async {
    const pill = SizedBox(key: Key('pill'), height: AppSizes.tapMin);
    final actions = [
      iconButton(AppIcons.plus, 'New event'),
      iconButton(AppIcons.settings, 'Settings'),
    ];
    Future<List<Rect>> buttons(AppTopBar bar) async {
      await pumpComponent(tester, bar, margins: false);
      return [
        for (var i = 0; i < actions.length; i++)
          tester.getRect(find.byType(AppIconButton).at(i)),
      ];
    }

    final home = await buttons(
      AppTopBar.home(actions: actions, selector: pill),
    );
    final tab = await buttons(
      AppTopBar.tabRoot(title: 'Events', actions: actions, selector: pill),
    );
    expect(tab, home);
    expect(
      tester.getCenter(find.byKey(const Key('pill'))).dy,
      moreOrLessEquals(tab.first.center.dy),
    );
    expect(
      tester.getRect(find.text('Events')).top,
      greaterThanOrEqualTo(tab.first.bottom),
    );
  });

  testWidgets('a pushed screen shows back with the parent name', (
    tester,
  ) async {
    var backs = 0;
    await pumpComponent(
      tester,
      AppTopBar.pushed(parentTitle: 'Home', onBack: () => backs++),
      margins: false,
    );
    expect(find.text('Home'), findsOneWidget);
    await tester.tap(find.bySemanticsLabel('Back to Home'));
    expect(backs, 1);
  });

  testWidgets('a back name that would not fit leaves the chevron alone', (
    tester,
  ) async {
    const parent = 'Friendsgiving at Jordan’s place';
    await pumpComponent(
      tester,
      pushedBar(parent),
      width: smallPhone,
      textScale: largestText,
      margins: false,
    );
    expect(find.text(parent), findsNothing);
    expect(find.bySemanticsLabel('Back to $parent'), findsOneWidget);
  });

  testWidgets('a form has Cancel, the title and a quiet Save until ready', (
    tester,
  ) async {
    await pumpComponent(tester, formBar, margins: false);
    expect(inkOf(tester, 'Cancel'), colors.textMuted);
    expect(inkOf(tester, 'New event'), colors.text);
    expect(inkOf(tester, 'Save'), colors.textSubtle);
  });

  testWidgets('the bar is on bg and at least top-bar tall', (tester) async {
    await pumpComponent(tester, tabRootBar, margins: false);
    final bar = tester.widget<ColoredBox>(
      find.descendant(
        of: find.byType(AppTopBar),
        matching: find.byType(ColoredBox),
      ),
    );
    expect(bar.color, colors.bg);
    expect(
      tester.getSize(find.byType(AppTopBar)).height,
      greaterThanOrEqualTo(AppSizes.topBar),
    );
  });

  for (final width in [smallPhone, largePhone]) {
    testWidgets('no form overflows at $width wide and the largest text', (
      tester,
    ) async {
      await pumpComponent(
        tester,
        Column(children: [homeBar, tabRootBar, pushedBar('Home'), formBar]),
        width: width,
        textScale: largestText,
        margins: false,
      );
      expect(tester.takeException(), isNull);
    });
  }

  group('at about 3.1x text, iPhone\'s largest (decision 28)', () {
    setUpAll(loadRoboto);

    testWidgets('a tab root\'s title stays one whole word on one line, '
        'shrunk to fit beside its actions on the smallest phone', (
      tester,
    ) async {
      await pumpComponent(
        tester,
        AppTopBar.tabRoot(
          title: 'Crew',
          actions: [iconButton(AppIcons.plus, 'New event')],
        ),
        width: smallPhone,
        textScale: 3.1,
        margins: false,
      );
      expect(tester.takeException(), isNull);
      final title = find.text('Crew');
      final paragraph = tester.renderObject<RenderParagraph>(
        find.descendant(of: title, matching: find.byType(RichText)),
      );
      // Laid out whole, on one line, then shrunk: never broken.
      expect(
        paragraph.size.width,
        greaterThanOrEqualTo(
          paragraph.getMinIntrinsicWidth(double.infinity) - 0.01,
        ),
      );
      expect(paragraph.didExceedMaxLines, isFalse);
      // Drawn shrunk, to the room beside the actions, never under them.
      final drawn = tester.getRect(
        find.descendant(of: title, matching: find.byType(RichText)),
      );
      final action = tester.getRect(find.byType(AppIconButton));
      expect(drawn.right, lessThanOrEqualTo(action.left));
      expect(drawn.width, lessThan(paragraph.size.width));
    });

    testWidgets('at the default size it is drawn at full size', (tester) async {
      await pumpComponent(tester, tabRootBar, margins: false);
      final title = find.descendant(
        of: find.text('Events'),
        matching: find.byType(RichText),
      );
      final paragraph = tester.renderObject<RenderBox>(title);
      expect(tester.getRect(title).size, paragraph.size);
    });
  });
}
