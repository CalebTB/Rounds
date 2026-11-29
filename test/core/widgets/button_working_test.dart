// A working button at about 3.1x on the smallest phone, with each working
// label in the strings, on the button that shows it: no word is broken,
// since the loader goes over the label once a word won't fit beside it
// (Button README, Loading), and the loader and label stay centred.
import 'dart:math' as math;

import 'package:flutter/rendering.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:rounds/core/theme/theme.dart';
import 'package:rounds/core/widgets/widgets.dart';

import '../../support/app_harness.dart' show largestTextScale, strings;
import '../../support/reachable.dart';
import '../../support/real_font.dart';
import 'harness.dart';

void main() {
  setUpAll(loadRoboto);

  // What each working button says, and its size: Join's and Your
  // profile's main button, the error state's Try again, and a section's
  // small Retry, which says Retry while it works.
  final working = [
    (strings.joinJoining, AppButtonSize.large),
    (strings.joinCreating('The Usuals'), AppButtonSize.large),
    (strings.profileSaving, AppButtonSize.large),
    (strings.errorStateTryingAgain, AppButtonSize.large),
    (strings.errorStateRetry, AppButtonSize.small),
  ];

  for (final bold in [false, true]) {
    for (final (label, size) in working) {
      testWidgets('working, "$label" (${size.name}): no word is broken and '
          'the loader and label are centred, at about 3.1x on the smallest '
          'phone${bold ? ', with Bold Text' : ''}', (tester) async {
        await pumpComponent(
          tester,
          // The setup screens' `space-6` margins: the page's `space-4` and
          // `space-2` more.
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: AppSpacing.space2),
            child: Center(
              child: AppButton(
                label: label,
                loadingLabel: label,
                size: size,
                loading: true,
                onPressed: () {},
              ),
            ),
          ),
          width: smallPhone,
          textScale: largestTextScale,
          boldText: bold,
        );
        await tester.pump(AppDurations.durationFast);
        expectNoBrokenWords(tester);

        final pill = tester.getRect(_pill());
        final loader = tester.getRect(find.byType(CirclesLoader));
        // The working face, the one shown: both faces say the label here.
        final shown = find.descendant(
          of: find.byWidgetPredicate(
            (widget) => widget is Visibility && widget.visible,
          ),
          matching: find.byWidgetPredicate(
            (widget) =>
                widget is RichText && widget.text.toPlainText() == label,
          ),
        );
        final words = tester.getRect(shown);
        final paragraph = tester.renderObject<RenderParagraph>(shown);
        final over = loader.bottom <= words.top;
        if (over) {
          // Over the label, `space-2` above it, each centred.
          expect(words.top - loader.bottom, AppSpacing.space2);
          expect(loader.center.dx, moreOrLessEquals(pill.center.dx));
          expect(words.center.dx, moreOrLessEquals(pill.center.dx));
          // Over only because a word would not fit beside it.
          expect(
            paragraph.getMinIntrinsicWidth(double.infinity),
            greaterThan(
              pill.width - _sides(size) * 2 - loader.width - AppSpacing.space2,
            ),
          );
        } else {
          // Beside the label, `space-2` before it, the two centred
          // together.
          expect(words.left - loader.right, AppSpacing.space2);
          expect(
            (loader.left + words.right) / 2,
            moreOrLessEquals(pill.center.dx),
          );
        }
      });
    }
  }

  // A button that can't be pressed can't start working, so it lays out no
  // working face: it is as tall as its own label, even where the working
  // face, the loader over the label, would be taller. Join's Continue with
  // nothing typed was 152 pt around a 68 pt label here.
  for (final keepsTone in [false, true]) {
    testWidgets('a button that can\'t be pressed is as tall as its label at '
        'about 3.1x on the smallest phone'
        '${keepsTone ? ', keeping its tone' : ''}', (tester) async {
      await pumpComponent(
        tester,
        Padding(
          padding: const EdgeInsets.symmetric(horizontal: AppSpacing.space2),
          child: AppButton(
            label: strings.joinContinue,
            onPressed: null,
            disabledKeepsTone: keepsTone,
          ),
        ),
        width: smallPhone,
        textScale: largestTextScale,
      );
      final label = tester.getSize(find.text(strings.joinContinue));
      expect(find.byType(Visibility), findsOneWidget);
      expect(
        tester.getSize(_pill()).height,
        math.max(AppSizes.buttonLg, label.height + AppSpacing.space2 * 2),
      );
      expectNoBrokenWords(tester);
    });
  }
}

/// The button's pill, its painted ground.
Finder _pill() => find
    .descendant(of: find.byType(AppButton), matching: find.byType(DecoratedBox))
    .first;

/// The button's own room at each side of its words.
double _sides(AppButtonSize size) =>
    size == AppButtonSize.small ? AppSpacing.space4 : AppSpacing.space5;
