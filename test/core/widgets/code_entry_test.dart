// The sign-in code entry (Motion 4 · Code entry; MvpCode, MvpCodeWrong,
// MvpCodeExpired): typing, paste, moving on at the sixth digit, checking,
// a wrong code and a right one, the expired look, Reduce Motion and what a
// screen reader finds.
import 'package:flutter/semantics.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:rounds/core/theme/theme.dart';
import 'package:rounds/core/widgets/code_entry/code_box.dart';
import 'package:rounds/core/widgets/code_entry/code_caret.dart';
import 'package:rounds/core/widgets/widgets.dart';

import 'choice_support.dart' show recordHaptics;
import 'code_entry_support.dart';
import 'harness.dart';

CodeHostState host() => codeHost.currentState!;

Future<void> pumpCode(
  WidgetTester tester, {
  CodeEntryStatus start = CodeEntryStatus.entering,
  bool reduceMotion = false,
}) => pumpComponent(
  tester,
  CodeHost(key: codeHost, start: start),
  reduceMotion: reduceMotion,
);

/// The digit in box [i], how far below its place it is and how clear.
({double below, double opacity}) landOf(WidgetTester tester, int i) {
  final digit = find.descendant(
    of: find.byType(CodeBox).at(i),
    matching: find.byWidgetPredicate(
      (w) => w is Text && w.style?.color != null,
    ),
  );
  final move = tester.widget<Transform>(
    find.ancestor(of: digit, matching: find.byType(Transform)).first,
  );
  final fade = tester.widget<Opacity>(
    find.ancestor(of: digit, matching: find.byType(Opacity)).first,
  );
  return (below: move.transform.getTranslation().y, opacity: fade.opacity);
}

void main() {
  testWidgets('empty, the first box is marked before anything is typed', (
    tester,
  ) async {
    await pumpCode(tester);
    expect(find.byType(CodeBox), findsNWidgets(6));
    expect(shownCode(tester), '      ');
    expect(boxLook(tester, 0).ring, colors.plum);
    for (var i = 1; i < 6; i++) {
      expect(boxLook(tester, i).ring, colors.fill);
      expect(boxLook(tester, i).ground, colors.surface);
    }
    expect(find.byType(CodeCaret), findsNothing);
    expect(find.text(helper), findsOneWidget);
  });

  testWidgets('typing fills the boxes in turn and marks the next one', (
    tester,
  ) async {
    await pumpCode(tester);
    await typeCode(tester, '482');
    await tester.pumpAndSettle();
    expect(shownCode(tester), '482   ');
    expect(boxLook(tester, 3).ring, colors.plum);
    for (final i in [0, 1, 2, 4, 5]) {
      expect(boxLook(tester, i).ring, colors.fill);
    }
    // The caret blinks in the next box while the keyboard is up.
    final caret = find.byType(CodeCaret);
    expect(caret, findsOneWidget);
    expect(
      find.descendant(of: find.byType(CodeBox).at(3), matching: caret),
      findsOneWidget,
    );
    expect(host().changes, ['4', '48', '482']);
    expect(host().completed, isEmpty);
  });

  testWidgets('a digit rises into its box on easeSettle in durationFast', (
    tester,
  ) async {
    await pumpCode(tester);
    await typeCode(tester, '4');
    final start = landOf(tester, 0);
    expect(start.below, closeTo(AppSpacing.space2, 0.01));
    expect(start.opacity, 0);
    await tester.pump(AppDurations.durationFast ~/ 2);
    final half = AppEasing.easeSettle.transform(0.5);
    expect(
      landOf(tester, 0).below,
      closeTo(AppSpacing.space2 * (1 - half), 0.01),
    );
    await tester.pump(AppDurations.durationFast ~/ 2);
    expect(landOf(tester, 0).below, 0);
    expect(landOf(tester, 0).opacity, 1);
  });

  testWidgets('only digits get in, and no more than six', (tester) async {
    await pumpCode(tester);
    await typeCode(tester, '4a8-');
    expect(shownCode(tester), '48    ');
    await tester.enterText(find.byType(TextField), '4829137');
    await tester.pump();
    expect(shownCode(tester), '482913');
  });

  testWidgets('a pasted code fills all six and moves on by itself', (
    tester,
  ) async {
    await pumpCode(tester);
    await tester.enterText(find.byType(TextField), 'Your code: 482 913');
    // Checking now: its loader breathes until the screen answers.
    await tester.pump(AppDurations.durationFast);
    expect(shownCode(tester), '482913');
    expect(host().completed, ['482913']);
    expect(host().status, CodeEntryStatus.checking);
  });

  testWidgets('a code pasted over digits already typed takes their place', (
    tester,
  ) async {
    await pumpCode(tester);
    await typeCode(tester, '12');
    // The phone puts the paste after the caret, at the end.
    await tester.enterText(find.byType(TextField), '12482913');
    await tester.pump(AppDurations.durationFast);
    expect(shownCode(tester), '482913');
    expect(host().completed, ['482913']);
  });

  testWidgets('the sixth digit, and only it, calls onComplete once', (
    tester,
  ) async {
    await pumpCode(tester);
    await typeCode(tester, '48291');
    expect(host().completed, isEmpty);
    await typeCode(tester, '3');
    expect(host().completed, ['482913']);
    // Checking: more keys and a delete change nothing.
    await tester.enterText(find.byType(TextField), '4829137');
    await tester.enterText(find.byType(TextField), '48291');
    await tester.pump();
    expect(shownCode(tester), '482913');
    expect(host().completed, ['482913']);
  });

  testWidgets('a quick check shows nothing new; a slow one shows the loader', (
    tester,
  ) async {
    await pumpCode(tester);
    await typeCode(tester, '482913');
    expect(host().status, CodeEntryStatus.checking);
    await tester.pump(AppDurations.durationFast);
    // No box is marked and no caret blinks while it checks.
    for (var i = 0; i < 6; i++) {
      expect(boxLook(tester, i).ring, colors.fill);
    }
    expect(find.byType(CodeCaret), findsNothing);
    await tester.pump(
      LoadingTiming.quietFor -
          AppDurations.durationFast -
          const Duration(milliseconds: 1),
    );
    expect(find.text(helper), findsOneWidget);
    expect(find.text(checking), findsNothing);
    await tester.pump(const Duration(milliseconds: 1));
    expect(find.text(checking), findsOneWidget);
    expect(find.byType(CirclesLoader), findsOneWidget);
    expect(find.text(helper), findsNothing);
  });

  testWidgets('a wrong code keeps its digits in danger rings and says so', (
    tester,
  ) async {
    final haptics = recordHaptics(tester);
    await pumpCode(tester);
    await typeCode(tester, '417209');
    host().answer(CodeEntryStatus.wrong);
    await tester.pump();
    expect(shownCode(tester), '417209');
    await tester.pumpAndSettle();
    for (var i = 0; i < 6; i++) {
      expect(boxLook(tester, i).ring, colors.danger);
      expect(boxLook(tester, i).ground, colors.surface);
      expect(boxLook(tester, i).ink, colors.text);
    }
    expect(find.text(wrong), findsOneWidget);
    expect(find.byType(CodeCaret), findsNothing);
    expect(haptics, ['HapticFeedbackType.errorNotification']);
    final said = tester.takeAnnouncements();
    expect(said, hasLength(1));
    expect(said.single.message, wrong);
    expect(said.single.assertiveness, Assertiveness.assertive);
  });

  testWidgets('a wrong code shakes the row once on easeGlide', (tester) async {
    await pumpCode(tester);
    await typeCode(tester, '417209');
    host().answer(CodeEntryStatus.wrong);
    await tester.pump();
    expect(shakeOf(tester), 0);
    // The first swing peaks at a fifth of durationBase.
    await tester.pump(AppDurations.durationBase ~/ 5);
    expect(shakeOf(tester), closeTo(-AppSpacing.space2, 0.01));
    await tester.pump(AppDurations.durationBase ~/ 5);
    expect(shakeOf(tester), closeTo(AppSpacing.space2, 0.01));
    await tester.pump(AppDurations.durationBase ~/ 5);
    expect(shakeOf(tester), closeTo(-AppSpacing.space1, 0.01));
    await tester.pump(AppDurations.durationBase);
    expect(shakeOf(tester), 0);
  });

  testWidgets('the wrong line rises into place as it fades in', (tester) async {
    await pumpCode(tester);
    await typeCode(tester, '417209');
    host().answer(CodeEntryStatus.wrong);
    await tester.pump();
    final line = find.ancestor(
      of: find.text(wrong),
      matching: find.byType(Transform),
    );
    expect(
      tester.widget<Transform>(line.first).transform.getTranslation().y,
      closeTo(AppSpacing.space2, 0.01),
    );
    await tester.pumpAndSettle();
    expect(
      tester.widget<Transform>(line.first).transform.getTranslation().y,
      0,
    );
  });

  testWidgets('after a wrong code the next key starts from the first box', (
    tester,
  ) async {
    await pumpCode(tester);
    await typeCode(tester, '417209');
    host().answer(CodeEntryStatus.wrong);
    await tester.pumpAndSettle();
    await typeCode(tester, '4');
    await tester.pumpAndSettle();
    expect(shownCode(tester), '4     ');
    expect(host().status, CodeEntryStatus.entering);
    expect(find.text(wrong), findsNothing);
    expect(find.text(helper), findsOneWidget);
    expect(boxLook(tester, 1).ring, colors.plum);
    expect(boxLook(tester, 0).ring, colors.fill);
    await typeCode(tester, '82913');
    expect(host().completed, ['417209', '482913']);
  });

  testWidgets('after a wrong code a delete clears all six', (tester) async {
    await pumpCode(tester);
    await typeCode(tester, '417209');
    host().answer(CodeEntryStatus.wrong);
    await tester.pumpAndSettle();
    await tester.enterText(find.byType(TextField), '41720');
    await tester.pumpAndSettle();
    expect(shownCode(tester), '      ');
    expect(boxLook(tester, 0).ring, colors.plum);
  });

  testWidgets('a right code turns the boxes mint one after another', (
    tester,
  ) async {
    final haptics = recordHaptics(tester);
    await pumpCode(tester);
    await typeCode(tester, '482913');
    await tester.pump(AppDurations.durationFast);
    host().answer(CodeEntryStatus.accepted);
    await tester.pump();
    // durationStagger in, the first box is on its way and the last waits.
    await tester.pump(AppDurations.durationStagger);
    expect(boxLook(tester, 0).ring, isNot(colors.fill));
    expect(boxLook(tester, 5).ring, colors.fill);
    await tester.pumpAndSettle();
    for (var i = 0; i < 6; i++) {
      expect(boxLook(tester, i).ground, colors.mintTint);
      expect(boxLook(tester, i).ring, colors.mint);
      expect(boxLook(tester, i).ink, colors.mintInk);
    }
    expect(find.text(accepted), findsOneWidget);
    expect(haptics, ['HapticFeedbackType.successNotification']);
    // The keyboard goes down.
    expect(tester.testTextInput.isVisible, isFalse);
  });

  testWidgets('an expired code shows empty boxes on fill and takes no keys', (
    tester,
  ) async {
    await pumpCode(tester, start: CodeEntryStatus.unavailable);
    for (var i = 0; i < 6; i++) {
      expect(boxLook(tester, i).ground, colors.fill);
      expect(boxLook(tester, i).ring, colors.fill);
    }
    expect(tester.widget<TextField>(find.byType(TextField)).enabled, isFalse);
    expect(find.text(helper), findsNothing);
  });

  testWidgets('one field, on the number keyboard, offered the code from Mail', (
    tester,
  ) async {
    await pumpCode(tester);
    final field = tester.widget<TextField>(find.byType(TextField));
    expect(find.byType(TextField), findsOneWidget);
    expect(field.keyboardType, TextInputType.number);
    expect(field.autofillHints, [AutofillHints.oneTimeCode]);
    expect(field.autocorrect, isFalse);
    expect(field.enableSuggestions, isFalse);
  });

  testWidgets('tapping the boxes opens the keyboard', (tester) async {
    await pumpCode(tester);
    // The unseen field over the boxes takes the tap.
    await tester.tapAt(tester.getCenter(find.byType(CodeBox).at(3)));
    await tester.pump();
    expect(tester.testTextInput.isVisible, isTrue);
    expect(find.byType(CodeCaret), findsOneWidget);
  });

  testWidgets('a screen reader finds one text field, named by the screen', (
    tester,
  ) async {
    final semantics = tester.ensureSemantics();
    await pumpCode(tester);
    await typeCode(tester, '48');
    expect(
      tester.getSemantics(find.byType(TextField)),
      isSemantics(
        label: codeLabel,
        value: '48',
        isTextField: true,
        isFocused: true,
        isEnabled: true,
      ),
    );
    // The boxes themselves aren't read: only the field's value says 48.
    expect(find.bySemanticsLabel(RegExp('^4\$')), findsNothing);
    expect(find.bySemanticsLabel(codeLabel), findsOneWidget);
    semantics.dispose();
  });

  group('with Reduce Motion on', () {
    testWidgets('a digit only fades in', (tester) async {
      await pumpCode(tester, reduceMotion: true);
      await typeCode(tester, '4');
      expect(landOf(tester, 0).below, 0);
      expect(landOf(tester, 0).opacity, 0);
      await tester.pump(AppDurations.durationFast ~/ 2);
      final opacity = landOf(tester, 0).opacity;
      expect(opacity, greaterThan(0));
      expect(opacity, lessThan(1));
      expect(landOf(tester, 0).below, 0);
      await tester.pump(AppDurations.durationFast ~/ 2);
      expect(landOf(tester, 0).opacity, 1);
    });

    testWidgets('a wrong code doesn\'t shake; its rings and line crossfade', (
      tester,
    ) async {
      await pumpCode(tester, reduceMotion: true);
      await typeCode(tester, '417209');
      host().answer(CodeEntryStatus.wrong);
      await tester.pump();
      final line = find.ancestor(
        of: find.text(wrong),
        matching: find.byType(Transform),
      );
      for (var t = 0; t < 5; t++) {
        expect(shakeOf(tester), 0);
        expect(
          tester.widget<Transform>(line.first).transform.getTranslation().y,
          0,
        );
        await tester.pump(AppDurations.durationBase ~/ 5);
      }
      // The ring took its full durationFast to turn: halfway it was neither.
      await typeCode(tester, '1');
      await typeCode(tester, '72093');
      await tester.pump(AppDurations.durationFast);
      host().answer(CodeEntryStatus.wrong);
      await tester.pump();
      await tester.pump(AppDurations.durationFast ~/ 2);
      final ring = boxLook(tester, 0).ring;
      expect(ring, isNot(colors.fill));
      expect(ring, isNot(colors.danger));
      await tester.pumpAndSettle();
      expect(boxLook(tester, 0).ring, colors.danger);
    });

    testWidgets('a right code turns every box mint at once, the tick fading', (
      tester,
    ) async {
      await pumpCode(tester, reduceMotion: true);
      await typeCode(tester, '482913');
      await tester.pump(AppDurations.durationFast);
      host().answer(CodeEntryStatus.accepted);
      await tester.pump();
      await tester.pump(AppDurations.durationFast ~/ 2);
      final first = boxLook(tester, 0).ring;
      expect(first, isNot(colors.fill));
      expect(boxLook(tester, 5).ring, first);
      final scales = find.descendant(
        of: find.byType(AppCodeEntry),
        matching: find.byWidgetPredicate(
          (w) => w is Transform && w.transform.getMaxScaleOnAxis() != 1,
        ),
      );
      expect(scales, findsNothing);
      await tester.pumpAndSettle();
      expect(boxLook(tester, 5).ring, colors.mint);
    });
  });
}
