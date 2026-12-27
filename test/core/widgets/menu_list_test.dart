import 'package:flutter/semantics.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:rounds/core/theme/theme.dart';
import 'package:rounds/core/widgets/widgets.dart';

import '../../support/real_font.dart';
import 'harness.dart';

void _none() {}

/// A colored mark, as a group's letter tile is.
const _mark = SizedBox.square(
  key: Key('mark'),
  dimension: AppSizes.avatarSm,
  child: ColoredBox(color: Color(0xFF6B4EFF)),
);

/// The line above the row titled [title], or nothing for a first row.
Finder lineOf(String title) => find.descendant(
  of: find.ancestor(of: find.text(title), matching: find.byType(AppMenuRow)),
  matching: find.byType(Divider),
);

Finder rowOf(String title) =>
    find.ancestor(of: find.text(title), matching: find.byType(AppMenuRow));

void main() {
  // Real letter widths, so "nothing overflows" means it fits on a phone.
  setUpAll(loadRoboto);

  testWidgets('the group has the text field\'s edge and no ground', (
    tester,
  ) async {
    await pumpComponent(
      tester,
      const AppMenuList(
        children: [
          AppMenuRow(title: 'Edit event', icon: AppIcons.more, onTap: _none),
          AppMenuRow(title: 'Share event', icon: AppIcons.share, onTap: _none),
        ],
      ),
    );
    final group = tester.widget<Container>(
      find
          .descendant(
            of: find.byType(AppMenuList),
            matching: find.byType(Container),
          )
          .first,
    );
    final edge = group.decoration! as BoxDecoration;
    expect(edge.border, Border.all(color: colors.fill, width: Hairlines.ring));
    expect(edge.borderRadius, BorderRadius.circular(AppRadii.radiusMd));
    expect(edge.color, isNull);
    expect(edge.boxShadow, isNull);
    expect(group.clipBehavior, Clip.antiAlias);
  });

  testWidgets('a row is row-min tall, space-3 in and space-4 from the end', (
    tester,
  ) async {
    await pumpComponent(
      tester,
      const AppMenuList(
        children: [
          AppMenuRow(title: 'Edit event', icon: AppIcons.more, onTap: _none),
          AppMenuRow(
            title: 'Share event',
            icon: AppIcons.share,
            onTap: _none,
            end: SizedBox.square(key: Key('end'), dimension: AppSizes.iconSm),
          ),
        ],
      ),
    );
    final group = tester.getRect(find.byType(AppMenuList));
    final row = tester.getRect(rowOf('Share event'));
    expect(row.height, AppSizes.rowMin);
    expect(row.left, group.left + Hairlines.ring);
    expect(row.right, group.right - Hairlines.ring);

    final icon = tester.getRect(
      find.descendant(of: rowOf('Share event'), matching: find.byType(AppIcon)),
    );
    // A 22 point icon in the middle of an icon-md wide box.
    expect(icon.size, const Size.square(MenuAmounts.icon));
    expect(icon.center.dx, row.left + AppSpacing.space3 + AppSizes.iconMd / 2);
    expect(icon.center.dy, row.center.dy);
    expect(
      tester.getTopLeft(find.text('Share event')).dx,
      row.left + AppSpacing.space3 + AppSizes.iconMd + AppSpacing.space3,
    );
    expect(
      tester.getRect(find.byKey(const Key('end'))).right,
      row.right - AppSpacing.space4,
    );
  });

  testWidgets(
    'the line runs from the words to space-4 short of the edge, and the '
    'first row has none',
    (tester) async {
      await pumpComponent(
        tester,
        const AppMenuList(
          children: [
            AppMenuRow(title: 'Edit event', icon: AppIcons.more, onTap: _none),
            AppMenuRow(
              title: 'The Usuals',
              detail: 'Friendsgiving on Sat',
              mark: _mark,
              onTap: _none,
            ),
            AppMenuRow(title: 'Remind them', detail: 'Once a day'),
          ],
        ),
      );
      expect(lineOf('Edit event'), findsNothing);
      final group = tester.getRect(find.byType(AppMenuList));
      final edge = group.right - Hairlines.ring - AppSpacing.space4;
      for (final title in ['The Usuals', 'Remind them']) {
        final line = tester.getRect(lineOf(title));
        expect(tester.widget<Divider>(lineOf(title)).color, colors.border);
        expect(line.top, tester.getRect(rowOf(title)).top);
        expect(line.left, tester.getTopLeft(find.text(title)).dx);
        expect(line.right, edge);
      }
      // After a mark of its own width, and with nothing leading.
      expect(
        tester.getTopLeft(find.text('The Usuals')).dx,
        tester.getRect(find.byKey(const Key('mark'))).right + AppSpacing.space3,
      );
      expect(
        tester.getTopLeft(find.text('Remind them')).dx,
        group.left + Hairlines.ring + AppSpacing.space3,
      );
    },
  );

  testWidgets('under a mark taller than the words, the line stays on the '
      'row\'s top edge and both sit in its middle', (tester) async {
    const tall = AppSizes.rowMin + AppSpacing.space4;
    Widget rows({Widget? endButton}) => AppMenuList(
      children: [
        const AppMenuRow(title: 'Game night', detail: 'Fri', onTap: _none),
        AppMenuRow(
          title: 'Friendsgiving',
          detail: 'Sat, Nov 28',
          mark: const SizedBox(
            key: Key('date'),
            width: AppSizes.tapMin,
            height: tall,
          ),
          onTap: _none,
          end: const AppIcon(AppIcons.check, key: Key('tick')),
          endButton: endButton,
        ),
        const AppMenuRow(title: 'Brunch', detail: 'Sun', onTap: _none),
      ],
    );
    for (final endButton in <Widget?>[
      null,
      const AppMenuRowButton(
        icon: AppIcons.close,
        semanticLabel: 'Remove',
        onTap: _none,
      ),
    ]) {
      await pumpComponent(tester, rows(endButton: endButton));
      final row = tester.getRect(rowOf('Friendsgiving'));
      expect(row.height, tall);
      for (final line in lineOf('Friendsgiving').evaluate()) {
        expect(tester.getRect(find.byWidget(line.widget)).top, row.top);
      }
      expect(tester.getRect(lineOf('Brunch')).top, row.bottom);
      final date = tester.getRect(find.byKey(const Key('date')));
      expect(date.top, row.top);
      expect(date.left, row.left + AppSpacing.space3);
      expect(
        tester.getTopLeft(find.text('Friendsgiving')).dx,
        date.right + AppSpacing.space3,
      );
      final words = tester
          .getRect(find.text('Friendsgiving'))
          .expandToInclude(tester.getRect(find.text('Sat, Nov 28')));
      expect(words.center.dy, moreOrLessEquals(row.center.dy));
      expect(
        tester.getRect(find.byKey(const Key('tick'))).center.dy,
        row.center.dy,
      );
    }
  });

  testWidgets('a mark leads from the right where the words read that way', (
    tester,
  ) async {
    await pumpComponent(
      tester,
      const Directionality(
        textDirection: TextDirection.rtl,
        child: AppMenuList(
          children: [
            AppMenuRow(title: 'The Usuals', mark: _mark, onTap: _none),
          ],
        ),
      ),
    );
    final row = tester.getRect(find.byType(AppMenuRow));
    final mark = tester.getRect(find.byKey(const Key('mark')));
    expect(mark.right, row.right - AppSpacing.space3);
    expect(
      tester.getRect(find.text('The Usuals')).right,
      mark.left - AppSpacing.space3,
    );
  });

  testWidgets('a group of one row has the edge and no line', (tester) async {
    await pumpComponent(
      tester,
      const AppMenuList(
        children: [
          AppMenuRow(title: 'Make it a round', detail: 'Keep the same crew'),
        ],
      ),
    );
    expect(find.byType(Divider), findsNothing);
    expect(find.byType(AppMenuList), findsOneWidget);
  });

  testWidgets('a title is bold over a second line, unless told', (
    tester,
  ) async {
    await pumpComponent(
      tester,
      const AppMenuList(
        children: [
          AppMenuRow(title: 'Alone'),
          AppMenuRow(title: 'Over a line', detail: 'The line'),
          AppMenuRow(title: 'Kept regular', detail: 'A line', strong: false),
          AppMenuRow(title: 'Made bold', strong: true),
        ],
      ),
    );
    FontWeight? weightOf(String text) =>
        tester.widget<Text>(find.text(text)).style?.fontWeight;
    expect(weightOf('Alone'), AppTextStyles.body.fontWeight);
    expect(weightOf('Over a line'), AppTextStyles.bodyStrong.fontWeight);
    expect(weightOf('Kept regular'), AppTextStyles.body.fontWeight);
    expect(weightOf('Made bold'), AppTextStyles.bodyStrong.fontWeight);
    expect(inkOf(tester, 'The line'), colors.textMuted);
    expect(
      tester.widget<Text>(find.text('The line')).style?.fontSize,
      AppTextStyles.footnote.fontSize,
    );
  });

  testWidgets('a destructive row is danger, icon and words', (tester) async {
    await pumpComponent(
      tester,
      const AppMenuList(
        children: [
          AppMenuRow(title: 'Edit event', icon: AppIcons.more, onTap: _none),
          AppMenuRow(
            title: 'Cancel event',
            icon: AppIcons.close,
            onTap: _none,
            destructive: true,
          ),
        ],
      ),
    );
    AppIcon iconOf(String title) => tester.widget<AppIcon>(
      find.descendant(of: rowOf(title), matching: find.byType(AppIcon)),
    );
    expect(iconOf('Edit event').color, colors.textMuted);
    expect(inkOf(tester, 'Edit event'), colors.text);
    expect(iconOf('Cancel event').color, colors.danger);
    expect(inkOf(tester, 'Cancel event'), colors.danger);
  });

  testWidgets('a tap anywhere on the row is the row\'s, its end included', (
    tester,
  ) async {
    var taps = 0;
    await pumpComponent(
      tester,
      AppMenuList(
        children: [
          AppMenuRow(
            title: 'The Usuals',
            detail: 'Friendsgiving on Sat',
            mark: _mark,
            onTap: () => taps++,
            end: const AppIcon(AppIcons.check, key: Key('tick')),
          ),
        ],
      ),
    );
    final row = tester.getRect(find.byType(AppMenuRow));
    await tester.tap(find.byKey(const Key('mark')));
    await tester.tap(find.text('The Usuals'));
    await tester.tap(find.byKey(const Key('tick')));
    await tester.tapAt(row.centerLeft + const Offset(1, 0));
    await tester.tapAt(row.centerRight - const Offset(1, 0));
    await tester.pumpAndSettle();
    expect(taps, 5);
  });

  testWidgets('a screen reader hears a row as a button, picked or not', (
    tester,
  ) async {
    final handle = tester.ensureSemantics();
    await pumpComponent(
      tester,
      const AppMenuList(
        children: [
          AppMenuRow(
            title: 'The Usuals',
            detail: 'Everyone',
            onTap: _none,
            selected: true,
          ),
          AppMenuRow(
            title: 'Climbing',
            detail: '4 people',
            onTap: _none,
            selected: false,
          ),
          AppMenuRow(
            title: 'Book club',
            detail: 'Nothing planned',
            onTap: _none,
            semanticLabel: 'Book club, nothing planned, 2 waiting',
          ),
        ],
      ),
    );
    SemanticsNode heard(String title) => tester.getSemantics(
      find.descendant(of: rowOf(title), matching: find.byType(Pressable)),
    );
    expect(
      heard('The Usuals'),
      matchesSemantics(
        label: 'The Usuals\nEveryone',
        isButton: true,
        hasEnabledState: true,
        isEnabled: true,
        hasTapAction: true,
        hasSelectedState: true,
        isSelected: true,
        isInMutuallyExclusiveGroup: true,
      ),
    );
    expect(
      heard('Climbing'),
      matchesSemantics(
        label: 'Climbing\n4 people',
        isButton: true,
        hasEnabledState: true,
        isEnabled: true,
        hasTapAction: true,
        hasSelectedState: true,
        isInMutuallyExclusiveGroup: true,
      ),
    );
    expect(
      heard('Book club'),
      matchesSemantics(
        label: 'Book club, nothing planned, 2 waiting',
        isButton: true,
        hasEnabledState: true,
        isEnabled: true,
        hasTapAction: true,
      ),
    );
    handle.dispose();
  });

  testWidgets('a choice that can\'t be picked now stays, takes no tap and '
      'is heard as a disabled button', (tester) async {
    final handle = tester.ensureSemantics();
    var taps = 0;
    await pumpComponent(
      tester,
      AppMenuList(
        children: [
          AppMenuRow(
            title: 'Pay with Venmo',
            detail: '@jordan',
            mark: _mark,
            onTap: () => taps++,
            disabled: true,
          ),
          const AppMenuRow(
            title: 'Copy the Zelle handle',
            detail: 'jordan@example.com',
            mark: _mark,
            disabled: true,
          ),
        ],
      ),
    );
    await tester.tap(find.text('Pay with Venmo'));
    await tester.pumpAndSettle();
    expect(taps, 0);
    for (final (title, label) in [
      ('Pay with Venmo', 'Pay with Venmo\n@jordan'),
      ('Copy the Zelle handle', 'Copy the Zelle handle\njordan@example.com'),
    ]) {
      expect(
        tester.getSemantics(
          find.descendant(of: rowOf(title), matching: find.byType(Pressable)),
        ),
        matchesSemantics(label: label, isButton: true, hasEnabledState: true),
      );
      expect(inkOf(tester, title), colors.text);
    }
    handle.dispose();
  });

  testWidgets('a row with no tap leaves its switch to do the work', (
    tester,
  ) async {
    var on = false;
    await pumpComponent(
      tester,
      StatefulBuilder(
        builder: (context, setState) => AppMenuList(
          children: [
            AppMenuRow(
              title: 'Automatic nudges',
              detail: 'Rounds reminds them for you',
              end: AppSwitch(
                value: on,
                onChanged: (value) => setState(() => on = value),
                semanticLabel: 'Automatic nudges',
              ),
            ),
          ],
        ),
      ),
    );
    expect(
      find.descendant(
        of: find.byType(AppMenuRow),
        matching: find.byType(Pressable),
      ),
      findsOneWidget,
      reason: 'only the switch presses',
    );
    await tester.tap(find.text('Automatic nudges'));
    await tester.pumpAndSettle();
    expect(on, isFalse);
    await tester.tap(find.byType(AppSwitch));
    await tester.pumpAndSettle();
    expect(on, isTrue);
  });

  group('a button at a row\'s end', () {
    Widget places({
      required VoidCallback onUse,
      required VoidCallback? onRemove,
      String detail = '12 Pine Road',
    }) => AppMenuList(
      children: [
        const AppMenuRow(title: 'Home', icon: AppIcons.place, onTap: _none),
        AppMenuRow(
          title: 'Lake house',
          detail: detail,
          icon: AppIcons.place,
          onTap: onUse,
          endButton: AppMenuRowButton(
            icon: AppIcons.close,
            semanticLabel: 'Remove Lake house from recent places',
            onTap: onRemove,
          ),
        ),
      ],
    );

    testWidgets('has its own tap, and the row keeps its own', (tester) async {
      var used = 0;
      var removed = 0;
      await pumpComponent(
        tester,
        places(onUse: () => used++, onRemove: () => removed++),
      );
      await tester.tap(find.byType(AppMenuRowButton));
      await tester.pumpAndSettle();
      expect((used, removed), (0, 1));
      await tester.tap(find.text('Lake house'));
      await tester.pumpAndSettle();
      expect((used, removed), (1, 1));
    });

    testWidgets('is tap-min wide, as tall as its row and ends space-1 from '
        'the edge', (tester) async {
      await pumpComponent(tester, places(onUse: _none, onRemove: _none));
      final group = tester.getRect(find.byType(AppMenuList));
      final row = tester.getRect(rowOf('Lake house'));
      final button = tester.getRect(find.byType(AppMenuRowButton));
      expect(button.width, AppSizes.tapMin);
      expect(button.height, greaterThanOrEqualTo(AppSizes.rowMin));
      expect(button.center.dy, row.center.dy);
      expect(button.right, group.right - Hairlines.ring - AppSpacing.space1);
      final icon = tester.widget<AppIcon>(
        find.descendant(
          of: find.byType(AppMenuRowButton),
          matching: find.byType(AppIcon),
        ),
      );
      expect(icon.color, colors.textSubtle);
      expect(icon.size, MenuAmounts.endButtonIcon);
    });

    testWidgets('the line carries on over it to space-4 short of the edge', (
      tester,
    ) async {
      await pumpComponent(tester, places(onUse: _none, onRemove: _none));
      final group = tester.getRect(find.byType(AppMenuList));
      final row = tester.getRect(rowOf('Lake house'));
      final parts = tester
          .widgetList<Divider>(lineOf('Lake house'))
          .toList(growable: false);
      expect(parts, hasLength(2));
      final first = tester.getRect(lineOf('Lake house').first);
      final second = tester.getRect(lineOf('Lake house').last);
      expect(first.left, tester.getTopLeft(find.text('Lake house')).dx);
      expect(first.right, second.left, reason: 'one unbroken line');
      expect(second.right, group.right - Hairlines.ring - AppSpacing.space4);
      expect(first.top, row.top);
      expect(second.top, row.top);
    });

    testWidgets('stays in the middle of a row grown tall', (tester) async {
      await pumpComponent(
        tester,
        places(
          onUse: _none,
          onRemove: _none,
          detail: 'The long way round the lake, past the boat house',
        ),
        width: smallPhone,
        textScale: largestText,
      );
      expect(tester.takeException(), isNull);
      final row = tester.getRect(rowOf('Lake house'));
      final button = tester.getRect(find.byType(AppMenuRowButton));
      expect(row.height, greaterThan(AppSizes.rowMin));
      expect(button.center.dy, moreOrLessEquals(row.center.dy));
      expect(tester.getRect(lineOf('Lake house').last).top, row.top);
    });

    testWidgets('that can\'t be tapped stays, dimmed, and is heard as '
        'disabled', (tester) async {
      final handle = tester.ensureSemantics();
      await pumpComponent(tester, places(onUse: _none, onRemove: null));
      expect(
        tester
            .widget<Opacity>(
              find.descendant(
                of: find.byType(AppMenuRowButton),
                matching: find.byType(Opacity),
              ),
            )
            .opacity,
        ComponentAmounts.subtleDisabledOpacity,
      );
      expect(
        tester.getSemantics(
          find.descendant(
            of: find.byType(AppMenuRowButton),
            matching: find.byType(Pressable),
          ),
        ),
        matchesSemantics(
          label: 'Remove Lake house from recent places',
          isButton: true,
          hasEnabledState: true,
        ),
      );
      handle.dispose();
    });
  });

  testWidgets('a row taken off the list folds away, and the new first row '
      'loses its line', (tester) async {
    var names = ['Home', 'Lake house', 'The pub'];
    late StateSetter change;
    await pumpComponent(
      tester,
      StatefulBuilder(
        builder: (context, setState) {
          change = setState;
          return AppMenuList(
            children: [
              UnfoldingList(
                children: [
                  for (final name in names)
                    AppMenuRow(
                      key: ValueKey(name),
                      title: name,
                      icon: AppIcons.place,
                      onTap: _none,
                    ),
                ],
              ),
            ],
          );
        },
      ),
    );
    expect(lineOf('Home'), findsNothing);
    expect(lineOf('Lake house'), findsOneWidget);
    final before = tester.getRect(find.byType(AppMenuList)).height;

    change(() => names = ['Lake house', 'The pub']);
    await tester.pump();
    await tester.pump(AppDurations.durationBase ~/ 2);
    final during = tester.getRect(find.byType(AppMenuList)).height;
    expect(during, lessThan(before));
    expect(during, greaterThan(before - AppSizes.rowMin));
    await tester.pumpAndSettle();

    expect(find.text('Home'), findsNothing);
    expect(lineOf('Lake house'), findsNothing);
    expect(lineOf('The pub'), findsOneWidget);
    expect(
      tester.getRect(find.byType(AppMenuList)).height,
      before - AppSizes.rowMin,
    );
  });

  testWidgets('long words wrap in full, or end in … where told', (
    tester,
  ) async {
    const long = 'The long way round the lake, past the boat house and on';
    await pumpComponent(
      tester,
      const AppMenuList(
        children: [
          AppMenuRow(title: long, detail: long, icon: AppIcons.place),
          AppMenuRow(
            title: '$long.',
            detail: '$long.',
            icon: AppIcons.place,
            titleMaxLines: 1,
            detailMaxLines: 1,
          ),
        ],
      ),
      width: smallPhone,
    );
    expect(tester.takeException(), isNull);
    final whole = tester.getRect(find.byType(AppMenuRow).first).height;
    final cut = tester.getRect(find.byType(AppMenuRow).last).height;
    expect(cut, AppSizes.rowMin);
    expect(whole, greaterThan(cut));
  });

  testWidgets('with wordsFit a word wider than its line shrinks whole', (
    tester,
  ) async {
    Widget rows({required bool wordsFit}) => AppMenuList(
      children: [
        AppMenuRow(
          title: 'Friendsgiving',
          detail: 'Thanksgiving-weekend',
          mark: _mark,
          onTap: _none,
          end: const AppIcon(AppIcons.check),
          wordsFit: wordsFit,
        ),
      ],
    );
    Iterable<double> scales() => tester
        .renderObjectList<RenderWidestWordFits>(find.byType(WidestWordFits))
        .map((fit) => fit.scale);

    await pumpComponent(
      tester,
      rows(wordsFit: true),
      width: smallPhone,
      textScale: 3.1,
    );
    expect(tester.takeException(), isNull);
    expect(scales(), hasLength(2), reason: 'each line fits on its own');
    expect(scales().first, lessThan(1));
    expect(
      tester.getSize(find.text('Friendsgiving')).height,
      lessThan(tester.getSize(find.byType(AppMenuRow)).height),
    );
    // One line at its own height: the word didn't break in two.
    final oneLine = TextPainter(
      text: TextSpan(
        text: 'Friendsgiving',
        style: tester.widget<Text>(find.text('Friendsgiving')).style,
      ),
      textDirection: TextDirection.ltr,
      textScaler: const TextScaler.linear(3.1),
    )..layout();
    addTearDown(oneLine.dispose);
    expect(
      tester.getSize(find.text('Friendsgiving')).height,
      moreOrLessEquals(oneLine.height, epsilon: 1),
    );

    await pumpComponent(tester, rows(wordsFit: true));
    expect(scales(), everyElement(1), reason: 'with room, nothing shrinks');

    await pumpComponent(tester, rows(wordsFit: false));
    expect(find.byType(WidestWordFits), findsNothing);
  });

  for (final width in [smallPhone, largePhone]) {
    testWidgets('nothing overflows at $width wide and the largest text', (
      tester,
    ) async {
      await pumpComponent(
        tester,
        AppMenuList(
          children: [
            const AppMenuRow(
              title: 'Add to calendar',
              icon: AppIcons.calendar,
              onTap: _none,
            ),
            const AppMenuRow(
              title: 'Wednesday climbing',
              detail: 'Friendsgiving on Saturday, November 28',
              mark: _mark,
              onTap: _none,
              end: AppIcon(AppIcons.check),
            ),
            AppMenuRow(
              title: 'Automatic nudges',
              detail: 'Rounds reminds them for you',
              end: AppSwitch(
                value: true,
                onChanged: (_) {},
                semanticLabel: 'Automatic nudges',
              ),
            ),
            const AppMenuRow(
              title: 'Lake house',
              detail: '12 Pine Road, Cedar Falls',
              icon: AppIcons.place,
              onTap: _none,
              endButton: AppMenuRowButton(
                icon: AppIcons.close,
                semanticLabel: 'Remove Lake house from recent places',
                onTap: _none,
              ),
            ),
          ],
        ),
        width: width,
        textScale: largestText,
      );
      expect(tester.takeException(), isNull);
      for (final row in tester.widgetList<AppMenuRow>(
        find.byType(AppMenuRow),
      )) {
        expect(
          tester.getRect(find.byWidget(row)).height,
          greaterThanOrEqualTo(AppSizes.rowMin),
        );
      }
    });
  }
}
