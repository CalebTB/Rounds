// Motion 76 · Search opens: the magnifying glass grows into the field,
// icon and all, and shrinks back on Cancel. Text never changes size, and
// Reduce Motion gets the fast crossfade.
import 'package:material_ui/material_ui.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:rounds/core/theme/theme.dart';
import 'package:rounds/core/widgets/widgets.dart';
import 'package:rounds/features/events/events_screen.dart';
import 'package:rounds/features/search/search_field.dart';
import 'package:rounds/features/search/search_open_motion.dart';

import '../../support/app_harness.dart';
import '../poll/poll_motion_test.dart' show reduceMotion;
import 'search_test_kit.dart';

/// The pill on its way between the glass and the field, if it is drawn.
final Finder travellingPill = find.descendant(
  of: find.byType(GlassToField),
  matching: find.byType(DecoratedBox),
);

/// The glass's own round button on the Events tab.
Rect glassCircle(WidgetTester tester) => tester.getRect(
  find.descendant(of: glass, matching: find.byType(AppIconButton)),
);

/// Half of the motion's length.
final Duration halfway = AppDurations.durationBase ~/ 2;

void main() {
  testWidgets('the glass grows into the field', (tester) async {
    final world = SearchWorld();
    await world.openEvents(tester);
    final from = glassCircle(tester);

    await tester.tap(glass);
    await tester.pump();
    await tester.pump();
    await tester.pump(halfway);

    // One pill, wider than the glass and not yet the field, with the
    // glass's icon riding in it.
    expect(travellingPill, findsOneWidget);
    final pill = tester.getRect(travellingPill);
    expect(pill.width, greaterThan(from.width));
    expect(pill.right, lessThanOrEqualTo(from.right));
    expect(
      find.descendant(
        of: find.byType(GlassToField),
        matching: find.byWidgetPredicate(
          (w) => w is AppIcon && w.icon == AppIcons.search,
        ),
      ),
      findsOneWidget,
    );

    await tester.pumpAndSettle();

    // At rest the field draws its own pill, where the travelling one
    // landed.
    expect(travellingPill, findsNothing);
    expect(find.byType(SearchField), findsOneWidget);
    expect(
      pill.width,
      lessThan(tester.getSize(find.byType(SearchField)).width),
    );
  });

  testWidgets('the field’s words ride in the pill, in and out', (tester) async {
    final world = SearchWorld();
    await world.openEvents(tester);
    final hint = find.text(strings.searchFieldHint('The Usuals'));

    await tester.tap(glass);
    await tester.pump();
    await tester.pump();
    await tester.pump(halfway);

    // The hint is there while the pill grows, moved along with the pill's
    // leading edge and never before it.
    expect(hint, findsOneWidget);
    final pill = tester.getRect(travellingPill);
    final riding = tester.getTopLeft(hint).dx;
    expect(riding, greaterThan(pill.left));

    await tester.pumpAndSettle();
    final resting = tester.getTopLeft(hint).dx;
    expect(resting, lessThan(riding));
    final size = tester.getSize(hint);

    // Out again: what was typed stays in the pill as it shrinks.
    await tester.enterText(
      find.descendant(
        of: find.byType(SearchField),
        matching: find.byType(EditableText),
      ),
      'la',
    );
    await tester.pumpAndSettle();
    final typed = find.descendant(
      of: find.byType(SearchField),
      matching: find.byType(EditableText),
    );
    final typedAt = tester.getTopLeft(typed).dx;
    await tester.tap(find.text(strings.searchCancel));
    await tester.pump();
    await tester.pump(halfway);
    expect(typed, findsOneWidget);
    expect(tester.getTopLeft(typed).dx, greaterThan(typedAt));
    expect(
      tester.getTopLeft(typed).dx,
      greaterThan(tester.getRect(travellingPill).left),
    );
    expect(size, isNot(Size.zero));
    await tester.pumpAndSettle();
  });

  testWidgets('Cancel shrinks the field back to the glass', (tester) async {
    final world = SearchWorld();
    await world.openSearch(tester);

    await tester.tap(find.text(strings.searchCancel));
    await tester.pump();
    await tester.pump(halfway);

    expect(travellingPill, findsOneWidget);
    expect(
      tester.getRect(travellingPill).width,
      lessThan(tester.getSize(find.byType(SearchField)).width),
    );

    await tester.pumpAndSettle();
    expect(searchPage, findsNothing);
    expect(find.byType(EventsScreen), findsOneWidget);
    expect(glass, findsOneWidget);
  });

  testWidgets('no text changes size while search opens', (tester) async {
    final world = SearchWorld();
    await world.openEvents(tester);

    await tester.tap(glass);
    await tester.pump();
    await tester.pump();
    await tester.pump(halfway);

    // Nothing that holds words is being scaled.
    final scaledWords = find.descendant(
      of: find.descendant(
        of: searchPage,
        matching: find.byWidgetPredicate(
          (w) => w is ScaleTransition && w.scale.value != 1,
        ),
      ),
      matching: find.byType(RichText),
    );
    expect(scaledWords, findsNothing);
    expect(
      tester.getSize(find.text(strings.searchCancel)),
      await _restingSize(tester, find.text(strings.searchCancel)),
    );
  });

  testWidgets('with Reduce Motion on, search crossfades in and out', (
    tester,
  ) async {
    reduceMotion(tester);
    final world = SearchWorld();
    await world.openEvents(tester);

    await tester.tap(glass);
    await tester.pump();
    await tester.pump();
    await tester.pump(AppDurations.durationFast ~/ 2);
    expect(travellingPill, findsNothing);
    expect(searchPage, findsOneWidget);

    // Open within the fast crossfade.
    await tester.pump(AppDurations.durationFast);
    expect(tester.hasRunningAnimations, isFalse);

    await tester.tap(find.text(strings.searchCancel));
    await tester.pump();
    await tester.pump(AppDurations.durationFast ~/ 2);
    expect(travellingPill, findsNothing);
    await tester.pump(AppDurations.durationFast);
    await tester.pump();
    expect(searchPage, findsNothing);
  });
}

/// The size [finder] has once the motion is over.
Future<Size> _restingSize(WidgetTester tester, Finder finder) async {
  final moving = tester.getSize(finder);
  await tester.pumpAndSettle();
  expect(tester.getSize(finder), moving);
  return tester.getSize(finder);
}
