// Menus piece 1 · Part B, the pickers (docs/sprints/menus-1-plan.md): its
// "Done when" lines, on the eight boards the part changes, each opened as
// its board shot opens it.
//
//   2. the pickers have the same edge, lines and spacing, and keep their
//      own marks, ticks, switches and words        -> group 2
//   4. every row does what it did before, and a screen reader hears what
//      it did before                               -> group 4; what a tap
//      does is each picker's own tests, unchanged
//   5. it holds on a small and a large phone and at the largest text
//      -> each picker's own sizes tests, unchanged: group_selector_sizes,
//      expense_form_sizes (Which event?, where no word may break),
//      whos_it_for, auto_nudges_row, make_round, chip_in_small_phone
//   7. every changed golden is listed            -> the pull request
//
// The edge itself (2px fill, radius-md, no ground) and the line's insets
// are the shared list's own test, test/core/widgets/menu_list_test.dart.
import 'package:flutter/semantics.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:rounds/core/theme/theme.dart';
import 'package:rounds/core/widgets/widgets.dart';
import 'package:rounds/features/event_form/circle_mark.dart';
import 'package:rounds/features/event_form/who_mark.dart';
import 'package:rounds/features/event_form/whos_it_for_row.dart';
import 'package:rounds/features/event_pay/pay_way_tiles.dart';
import 'package:rounds/features/expense_form/expense_event_row.dart';
import 'package:rounds/features/groups/selector/group_selector_row.dart';
import 'package:rounds/features/groups/selector/group_selector_tile.dart';
import 'package:rounds/features/groups/selector/one_off_mark.dart';
import 'package:rounds/features/waiting/auto/auto_nudges_tile.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../board_shots/board_shots.dart';
import '../core/widgets/harness.dart';

/// Each board, with how many rows each of its lists has, top to bottom.
const _lists = {
  'V2SelectorOpen': [3],
  'V2CostPay': [3],
  'V2BdayChipInPay': [3],
  'V2NudgeAuto': [3, 3],
  'V2CircleWho': [5],
  'V2CreateWhoSheet': [3],
  'V2RoundSheet': [1],
  'MvpExpenseEvent': [4],
};

/// What a screen reader heard on each picker before it moved onto the
/// shared list, read from the app at d4368f2: each node's label (its lines
/// joined by " / "), its role when it has one, its flags and its actions.
const _heardBefore = {
  'V2SelectorOpen': [
    ' | isSelected,hasSelectedState | ',
    'The Usuals, Next: Friendsgiving · Sat, You are here | isButton,hasEnabledState,isEnabled | tap',
    ' | hasSelectedState | ',
    'Work Friends, Next: Trivia night · Thu, 1 waiting on you | isButton,hasEnabledState,isEnabled | tap',
    ' | hasSelectedState | ',
    'Roommates, Nothing planned | isButton,hasEnabledState,isEnabled | tap',
  ],
  'V2CostPay': [
    'Ways to pay |  | ',
    'Pay with Venmo / Opens Venmo with \$15.00 filled in | isButton,hasEnabledState,isEnabled | tap',
    'Pay with Cash App / Opens Cash App with \$15.00 filled in | isButton,hasEnabledState,isEnabled | tap',
    'Copy Jordan’s Zelle / Zelle has no pay link, so the handle is copied | isButton,hasEnabledState,isEnabled | tap',
  ],
  'V2BdayChipInPay': [
    'Ways to pay |  | ',
    'Pay with Venmo / Opens Venmo with \$30.00 filled in | isButton,hasEnabledState,isEnabled | tap',
    'Pay with Cash App / Opens Cash App with \$30.00 filled in | isButton,hasEnabledState,isEnabled | tap',
    'Copy Jordan’s Zelle / Zelle has no pay link, so the handle is copied | isButton,hasEnabledState,isEnabled | tap',
  ],
  'V2NudgeAuto': [
    'What Rounds asks about / Answers / People who haven’t said if they’re coming / Payments / People who still owe for this event / The bring list / While things still need someone |  | ',
    'Answers | hasEnabledState,isEnabled,hasToggledState,isToggled | tap',
    'Payments | hasEnabledState,isEnabled,hasToggledState,isToggled | tap',
    'The bring list | hasEnabledState,isEnabled,hasToggledState | tap',
    'HOW OFTEN AT MOST | isHeader | ',
    'Once a day / The most Rounds will ask | isButton,hasEnabledState,isEnabled,isInMutuallyExclusiveGroup,hasSelectedState | tap',
    'Every 2 days / A gentler pace / Picked | isSelected,isButton,hasEnabledState,isEnabled,isInMutuallyExclusiveGroup,hasSelectedState | tap',
    'Once a week / For plans that are far off | isButton,hasEnabledState,isEnabled,isInMutuallyExclusiveGroup,hasSelectedState | tap',
  ],
  'V2CircleWho': [
    ' | radioGroup |  | ',
    'The Usuals / Everyone in the group is invited. / Picked | isSelected,isButton,hasEnabledState,isEnabled,isInMutuallyExclusiveGroup,hasSelectedState | tap',
    'Climbers / A circle in The Usuals. Just its 4 people are invited. | isButton,hasEnabledState,isEnabled,isInMutuallyExclusiveGroup,hasSelectedState | tap',
    'Book club / A circle in The Usuals. Just its 3 people are invited. | isButton,hasEnabledState,isEnabled,isInMutuallyExclusiveGroup,hasSelectedState | tap',
    'The Usuals + guests / The group, plus anyone you send the link to. Guests see this event and nothing else. | isButton,hasEnabledState,isEnabled,isInMutuallyExclusiveGroup,hasSelectedState | tap',
    'Just a guest list / A one-off with no group. Only people with the link are invited. | isButton,hasEnabledState,isEnabled,isInMutuallyExclusiveGroup,hasSelectedState | tap',
  ],
  'V2CreateWhoSheet': [
    ' | radioGroup |  | ',
    'The Usuals / Everyone in the group is invited. / Picked | isSelected,isButton,hasEnabledState,isEnabled,isInMutuallyExclusiveGroup,hasSelectedState | tap',
    'The Usuals + guests / The group, plus anyone you send the link to. Guests see this event and nothing else. | isButton,hasEnabledState,isEnabled,isInMutuallyExclusiveGroup,hasSelectedState | tap',
    'Just a guest list / A one-off with no group. Only people with the link are invited. | isButton,hasEnabledState,isEnabled,isInMutuallyExclusiveGroup,hasSelectedState | tap',
  ],
  'V2RoundSheet': [
    'Start a group with these 6 / Everyone who came is invited. This night becomes the group’s first past event. | isButton,hasEnabledState,isEnabled,isInMutuallyExclusiveGroup,hasSelectedState | tap',
  ],
  'MvpExpenseEvent': [
    ' | radioGroup |  | ',
    'Friendsgiving / Today · 7 going / Picked | isSelected,isButton,hasEnabledState,isEnabled,isInMutuallyExclusiveGroup,hasSelectedState | tap',
    'Pizza + Mario Kart / Next Thursday · 5 going | isButton,hasEnabledState,isEnabled,isInMutuallyExclusiveGroup,hasSelectedState | tap',
    'Holiday party / Dec 12 · 2 going | isButton,hasEnabledState,isEnabled,isInMutuallyExclusiveGroup,hasSelectedState | tap',
    'Secret Santa swap / Dec 19 · 1 going | isButton,hasEnabledState,isEnabled,isInMutuallyExclusiveGroup,hasSelectedState | tap',
  ],
};

Future<void> _open(WidgetTester tester, String board) async {
  SharedPreferences.setMockInitialValues({});
  await boardShots.singleWhere((shot) => shot.board == board).open(tester);
}

/// Every node a screen reader would stop at or pass through, in order.
List<String> _heard(WidgetTester tester) {
  final lines = <String>[];
  void walk(SemanticsNode node) {
    final data = node.getSemanticsData();
    lines.add(
      [
        data.label.replaceAll('\n', ' / '),
        if (data.role != SemanticsRole.none) data.role.name,
        data.flagsCollection.toStrings().join(','),
        [
          for (final action in SemanticsAction.values)
            if (data.hasAction(action)) action.name,
        ].join(','),
      ].join(' | '),
    );
    node.visitChildren((child) {
      walk(child);
      return true;
    });
  }

  walk(tester.getSemantics(find.byType(MaterialApp)));
  return lines;
}

Finder _in(Finder of, Type type) =>
    find.descendant(of: of, matching: find.byType(type));

Finder _ticksIn(Finder of) => find.descendant(
  of: of,
  matching: find.byWidgetPredicate(
    (widget) => widget is AppIcon && widget.icon == AppIcons.check,
  ),
);

void main() {
  final iphone = TargetPlatformVariant.only(TargetPlatform.iOS);

  group('2. one bordered list, and each picker keeps its own marks, ticks, '
      'switches and words', () {
    for (final MapEntry(key: board, value: rows) in _lists.entries) {
      testWidgets('$board: every row sits in a list, under a line unless it '
          'is the list\'s first', (tester) async {
        await _open(tester, board);
        final lists = find.byType(AppMenuList);
        expect(lists, findsNWidgets(rows.length));
        for (final (place, count) in rows.indexed) {
          final list = lists.at(place);
          expect(_in(list, AppMenuRow), findsNWidgets(count));
          expect(_in(list, Divider), findsNWidgets(count - 1));
        }
        expect(
          find.byType(AppMenuRow),
          findsNWidgets(rows.fold(0, (sum, count) => sum + count)),
          reason: 'no row outside a list',
        );
      }, variant: iphone);
    }

    testWidgets('the group menu keeps each group\'s letter, the count and '
        'the tick, and no row has a ground at rest', (tester) async {
      await _open(tester, 'V2SelectorOpen');
      final rows = find.byType(GroupSelectorRow);
      expect(_in(rows, GroupSelectorTile), findsNWidgets(3));
      expect(_in(rows, AppChip), findsOneWidget);
      expect(_ticksIn(rows), findsOneWidget);
      expect(_ticksIn(rows.first), findsOneWidget, reason: 'The Usuals');
      for (final row in rows.evaluate()) {
        final ground = tester.widget<ColoredBox>(
          _in(
            _in(find.byWidget(row.widget), PickedRowGround),
            ColoredBox,
          ).first,
        );
        expect(ground.color.a, 0);
      }
    }, variant: iphone);

    testWidgets('picking a group still turns its row fill (Motion 18)', (
      tester,
    ) async {
      await _open(tester, 'V2SelectorOpen');
      final row = find.ancestor(
        of: find.text('Work Friends'),
        matching: find.byType(GroupSelectorRow),
      );
      final fill = tester.element(row).colors.fill;
      ColoredBox ground() => tester.widget<ColoredBox>(
        _in(_in(row, PickedRowGround), ColoredBox).first,
      );
      expect(ground().color.a, 0);
      await tester.tap(row);
      await tester.pump();
      await tester.pump(AppDurations.durationPress);
      expect(ground().color, fill);
      await tester.pumpAndSettle();
    }, variant: iphone);

    for (final board in ['V2CostPay', 'V2BdayChipInPay']) {
      testWidgets('$board: the ways to pay keep their letters', (tester) async {
        await _open(tester, board);
        final list = find.byType(AppMenuList);
        for (final letter in ['V', 'C', 'Z']) {
          expect(
            find.descendant(of: list, matching: find.text(letter)),
            findsOneWidget,
          );
        }
      }, variant: iphone);
    }

    testWidgets('Automatic nudges keeps its three switches and the tick on '
        'the pace picked', (tester) async {
      await _open(tester, 'V2NudgeAuto');
      final lists = find.byType(AppMenuList);
      expect(_in(lists.at(0), AppSwitch), findsNWidgets(3));
      expect(_ticksIn(lists.at(1)), findsOneWidget);
      expect(
        _ticksIn(find.widgetWithText(AutoNudgesTile, 'Every 2 days')),
        findsOneWidget,
      );
    }, variant: iphone);

    testWidgets('Who\'s it for keeps the group\'s letter, each circle\'s '
        'mark, the ticket and the tick', (tester) async {
      await _open(tester, 'V2CircleWho');
      final rows = find.byType(WhosItForRow);
      expect(_in(rows, WhoMark), findsNWidgets(4));
      expect(_in(rows, CircleMark), findsNWidgets(2));
      expect(_in(rows, OneOffMark), findsOneWidget);
      expect(_ticksIn(rows), findsOneWidget);
      expect(_ticksIn(rows.first), findsOneWidget);
    }, variant: iphone);

    testWidgets('Make it a round is a list of one row, its people icon '
        'plain', (tester) async {
      await _open(tester, 'V2RoundSheet');
      final row = tester.widget<AppMenuRow>(find.byType(AppMenuRow));
      expect(row.icon, AppIcons.tabCrew);
      expect(row.mark, isNull);
    }, variant: iphone);

    testWidgets('Which event? keeps each date, on the ground it has on the '
        'Events tab, and the circle at each row\'s end', (tester) async {
      await _open(tester, 'MvpExpenseEvent');
      final rows = find.byType(ExpenseEventRow);
      final dates = tester.widgetList<DateTile>(_in(rows, DateTile));
      expect(dates, hasLength(4));
      for (final date in dates) {
        expect(date.state, DateTileState.answered);
      }
      expect(_ticksIn(rows), findsOneWidget);
      expect(_ticksIn(rows.first), findsOneWidget, reason: 'Friendsgiving');
    }, variant: iphone);
  });

  group('4. a screen reader hears what it did before', () {
    for (final MapEntry(key: board, value: before) in _heardBefore.entries) {
      testWidgets(board, (tester) async {
        final semantics = tester.ensureSemantics();
        await _open(tester, board);
        final heard = _heard(tester);
        final from = heard.indexOf(before.first);
        expect(from, isNot(-1), reason: 'not heard: ${before.first}');
        expect(heard.sublist(from, from + before.length), before);
        semantics.dispose();
      }, variant: iphone);
    }

    testWidgets('a way to pay that can\'t be used now, as offline, is still '
        'heard as a button, one that is off, and a tap does nothing', (
      tester,
    ) async {
      final semantics = tester.ensureSemantics();
      var taps = 0;
      await pumpComponent(
        tester,
        PayWayTiles(
          label: 'Ways to pay',
          ways: [
            const PayWay(
              mark: 'V',
              title: 'Pay with Venmo',
              detail: 'Opens Venmo',
              onTap: null,
            ),
            PayWay(
              mark: 'C',
              title: 'Pay with Cash App',
              detail: 'Opens Cash App',
              onTap: () => taps++,
            ),
          ],
        ),
      );
      expect(
        tester.getSemantics(find.text('Pay with Venmo')),
        matchesSemantics(
          label: 'Pay with Venmo\nOpens Venmo',
          isButton: true,
          hasEnabledState: true,
          isEnabled: false,
        ),
      );
      expect(
        tester.getSemantics(find.text('Pay with Cash App')),
        matchesSemantics(
          label: 'Pay with Cash App\nOpens Cash App',
          isButton: true,
          hasEnabledState: true,
          isEnabled: true,
          hasTapAction: true,
        ),
      );
      await tester.tap(find.text('Pay with Venmo'));
      expect(taps, 0);
      await tester.tap(find.text('Pay with Cash App'));
      expect(taps, 1);
      await tester.pumpAndSettle();
      semantics.dispose();
    });
  });
}
