// BalanceRow (MvpMoney's You owe and Owed to you rows): the face, the
// name and what it is for, the amount in its colour, and an action; a tap
// on the row opens the balance and one on the action is the action's alone
// (Caleb, Dec 24); no chevron; a Nudge that becomes "Nudged" stays at the
// row's end; it holds at the smallest and largest phone and the largest
// text (Sprint 10).
import 'package:flutter/gestures.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:rounds/core/theme/theme.dart';
import 'package:rounds/core/widgets/widgets.dart';

import '../../support/reachable.dart';
import '../../support/real_font.dart';
import 'harness.dart';

Widget row({
  bool owedToYou = false,
  VoidCallback? onAction,
  VoidCallback? onTap,
  String amount = r'$18',
}) => AppListGroup(
  children: [
    BalanceRow(
      leading: const AppAvatar(name: 'Jordan', color: AvatarColor.plum),
      title: 'Jordan',
      subtitle: 'Cabin weekend',
      amount: amount,
      owedToYou: owedToYou,
      onTap: onTap,
      action: AppButton(
        label: 'Pay',
        size: AppButtonSize.small,
        tone: AppButtonTone.accent,
        onPressed: onAction ?? () {},
      ),
    ),
  ],
);

/// Alex's row on Home, with a Nudge in [state].
Widget nudgeRow(
  NudgeButtonState state, {
  String amount = r'$12',
  VoidCallback? onTap,
}) => AppListGroup(
  children: [
    BalanceRow(
      leading: const AppAvatar(name: 'Alex', color: AvatarColor.lavender),
      title: 'Alex owes you',
      subtitle: 'Pizza night',
      amount: amount,
      owedToYou: true,
      onTap: onTap,
      action: NudgeButton(state: state, keepsWidth: false, onPressed: () {}),
    ),
  ],
);

void main() {
  setUpAll(loadRoboto);

  testWidgets('the amount you owe is text; owed to you is mint-ink', (
    tester,
  ) async {
    await pumpComponent(tester, row());
    expect(inkOf(tester, r'$18'), colors.text);
    await pumpComponent(tester, row(owedToYou: true));
    expect(inkOf(tester, r'$18'), colors.mintInk);
  });

  testWidgets('with no onTap the row is not tappable itself: its action is '
      'the only target; no chevron', (tester) async {
    var acted = 0;
    await pumpComponent(tester, row(onAction: () => acted++));
    await tester.tap(find.text('Cabin weekend'), warnIfMissed: false);
    await tester.pumpAndSettle();
    expect(acted, 0);
    expect(
      find.ancestor(
        of: find.text('Cabin weekend'),
        matching: find.byType(Pressable),
      ),
      findsNothing,
    );
    await tester.tap(find.text('Pay').first);
    await tester.pumpAndSettle();
    expect(acted, 1);
    expect(find.byType(AppRowChevron), findsNothing);
  });

  testWidgets('with onTap, the row opens and its action acts, each alone; '
      'no chevron', (tester) async {
    var acted = 0;
    var opened = 0;
    await pumpComponent(
      tester,
      row(onAction: () => acted++, onTap: () => opened++),
    );
    await tester.tap(find.text('Cabin weekend'));
    await tester.pumpAndSettle();
    expect((opened, acted), (1, 0));
    await tester.tap(find.text('Pay').first);
    await tester.pumpAndSettle();
    expect((opened, acted), (1, 1));
    expect(find.byType(AppRowChevron), findsNothing);

    // Holding the action presses it, and leaves the row as it is.
    final before = tester.getRect(find.text('Jordan'));
    final hold = await tester.startGesture(
      tester.getCenter(find.text('Pay').first),
    );
    await tester.pump(kPressTimeout * 2);
    await tester.pump(AppDurations.durationPress);
    expect(tester.getRect(find.text('Jordan')), before);
    await hold.up();
    await tester.pumpAndSettle();
    expect((opened, acted), (1, 2));
  });

  testWidgets('a tap while the nudge is on its way opens nothing', (
    tester,
  ) async {
    var opened = 0;
    await pumpComponent(
      tester,
      nudgeRow(NudgeButtonState.sending, onTap: () => opened++),
    );
    await tester.tap(find.byType(NudgeButton));
    await tester.pumpAndSettle();
    expect(opened, 0);
  });

  // iPhone 17 Pro Max, iPhone 17, iPhone SE, and a small Android phone.
  for (final width in [440.0, 390.0, 375.0, 360.0]) {
    for (final amount in [r'$12', r'$120', r'$48.50']) {
      testWidgets('$amount: a Nudge that becomes "Nudged" stays at the end '
          'beside the words at $width wide', (tester) async {
        for (final state in NudgeButtonState.values) {
          await pumpComponent(
            tester,
            nudgeRow(state, amount: amount),
            width: width,
          );
          await tester.pumpAndSettle();
          final box = tester.getRect(find.byType(BalanceRow));
          final button = tester.getRect(find.byType(NudgeButton));
          expect(button.right, closeTo(box.right - AppSpacing.space4, 0.5));
          expect(button.center.dy, closeTo(box.center.dy, 0.5));
          expect(
            tester.getRect(find.text(amount)).center.dy,
            closeTo(box.center.dy, 0.5),
          );
          // The title is read whole, wrapping if it needs to.
          final title = tester.renderObject<RenderParagraph>(
            find.text('Alex owes you'),
          );
          expect(title.didExceedMaxLines, isFalse);
        }
      });
    }
  }

  for (final width in [440.0, 390.0, 375.0, 360.0, 320.0]) {
    for (final scale in [1.12, 1.24, 1.35]) {
      testWidgets('nothing is cut short once Nudged at $width wide and '
          '${scale}x text', (tester) async {
        for (final amount in [r'$12', r'$48.50', r'$1,234.56']) {
          await pumpComponent(
            tester,
            nudgeRow(NudgeButtonState.nudged, amount: amount),
            width: width,
            textScale: scale,
          );
          await tester.pumpAndSettle();
          expect(tester.takeException(), isNull);
          expectNoBrokenWords(tester);
          for (final words in ['Alex owes you', 'Pizza night', amount]) {
            final paragraph = tester.renderObject<RenderParagraph>(
              find.text(words),
            );
            expect(paragraph.didExceedMaxLines, isFalse, reason: words);
          }
        }
      });
    }
  }

  testWidgets('a new amount rolls in (Motion 11 · Amount stepper)', (
    tester,
  ) async {
    await pumpComponent(tester, row());
    await pumpComponent(tester, row(amount: r'$30'));
    await tester.pump(AppDurations.durationFast ~/ 4);
    final rolling = tester.widget<Opacity>(
      find
          .ancestor(of: find.text(r'$30'), matching: find.byType(Opacity))
          .first,
    );
    expect(rolling.opacity, lessThan(1));
    await tester.pumpAndSettle();
    expect(find.text(r'$30'), findsOneWidget);
  });

  for (final width in [smallPhone, largePhone]) {
    for (final scale in [1.0, largestText, 3.1]) {
      testWidgets('holds at $width wide and ${scale}x text', (tester) async {
        await pumpComponent(
          tester,
          row(amount: r'$1,234.56'),
          width: width,
          textScale: scale,
        );
        expect(tester.takeException(), isNull);
        expectNoBrokenWords(tester);
      });
    }
  }
}
