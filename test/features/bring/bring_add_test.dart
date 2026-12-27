// The bring list's Add tile and field (MvpBring, MvpBringEmpty): opening it
// in place, adding thing after thing, closing it, its cap, a full list and
// what a turned-away add says.
import 'dart:async';

import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:rounds/core/config/bring_limits.dart';
import 'package:rounds/core/theme/theme.dart';
import 'package:rounds/core/widgets/widgets.dart';
import 'package:rounds/features/bring/data/bring_failure.dart';
import 'package:rounds/features/bring/screen/bring_empty.dart';
import 'package:rounds/features/bring/screen/bring_field_tile.dart';

import '../../support/app_harness.dart';
import 'bring_screen_kit.dart';

void main() {
  Finder field() => onBring(find.byType(EditableText));
  Finder addTile() => onBring(find.byType(AppAddTile));
  Future<void> pressReturn(WidgetTester tester) =>
      tester.testTextInput.receiveAction(TextInputAction.done);
  bool focused(WidgetTester tester) =>
      tester.widget<EditableText>(field()).focusNode.hasFocus;

  BringWorld rolls() {
    final world = BringWorld(alex);
    world.bring.put('Rolls', by: sam);
    return world;
  }

  group('an empty list', () {
    testWidgets('has the Add tile at the bottom and says what to add', (
      tester,
    ) async {
      final world = BringWorld(alex);
      await world.pump(tester);
      await world.open(tester);

      expect(onBring(find.text(strings.bringLineEmpty)), findsOneWidget);
      expect(addTile(), findsOneWidget);
      expect(onBring(find.byType(BringFieldTile)), findsNothing);
      expect(onBring(find.byType(BringEmpty)), findsOneWidget);
      expect(onBring(find.text(strings.bringEmptyTitle)), findsOneWidget);
      final foot = tester.widget<Text>(
        onBring(find.text(strings.bringEmptyFoot)),
      );
      expect(foot.textAlign, TextAlign.center);
      // The empty state and its line sit above the Add tile, which is
      // pinned at the bottom of the screen, above the tabs.
      final tile = tester.getRect(addTile());
      expect(
        tester.getRect(onBring(find.text(strings.bringEmptyFoot))).bottom,
        lessThan(tile.top),
      );
      final tabs = tester.getRect(find.byType(AppTabBar));
      expect(tabs.top - tile.bottom, AppSpacing.space4);

      // The tile opens the field; losing focus empty closes it again.
      await tester.tap(addTile());
      await tester.pumpAndSettle();
      expect(field(), findsOneWidget);
      expect(onBring(find.text(strings.bringAddHint)), findsOneWidget);
      expect(onBring(find.text(strings.bringAddNote)), findsOneWidget);
      FocusManager.instance.primaryFocus?.unfocus();
      await tester.pumpAndSettle();
      expect(field(), findsNothing);
      expect(addTile(), findsOneWidget);
    });

    testWidgets('takes thing after thing, then closes on an empty return', (
      tester,
    ) async {
      final world = BringWorld(alex);
      await world.pump(tester);
      await world.open(tester);

      await tester.tap(addTile());
      await tester.pumpAndSettle();
      await tester.enterText(field(), '  Pie  ');
      await pressReturn(tester);
      await tester.pumpAndSettle();
      expect(world.bring.adds, ['Pie']);
      expect(rowLabels(tester), ['Pie']);
      expect(onBring(find.text(strings.bringLine(0, 1))), findsOneWidget);
      expect(onBring(find.byType(BringEmpty)), findsNothing);
      // Still open, empty, for the next thing.
      expect(tester.widget<EditableText>(field()).controller.text, isEmpty);
      expect(focused(tester), isTrue);

      await tester.enterText(field(), 'Ice');
      await pressReturn(tester);
      await tester.pumpAndSettle();
      expect(rowLabels(tester), ['Pie', 'Ice']);

      await pressReturn(tester);
      await tester.pumpAndSettle();
      expect(field(), findsNothing);
      expect(addTile(), findsOneWidget);
      expect(world.bring.adds, ['Pie', 'Ice']);
    });
  });

  testWidgets('the Add tile opens the field in place, focused', (tester) async {
    final world = rolls();
    await world.pump(tester);
    await world.open(tester);
    expect(field(), findsNothing);

    await tester.tap(addTile());
    await tester.pumpAndSettle();
    expect(addTile(), findsNothing);
    expect(field(), findsOneWidget);
    expect(focused(tester), isTrue);

    FocusManager.instance.primaryFocus?.unfocus();
    await tester.pumpAndSettle();
    expect(field(), findsNothing);
    expect(addTile(), findsOneWidget);
  });

  testWidgets('Add and the field crossfade, both ways', (tester) async {
    final world = rolls();
    await world.pump(tester);
    await world.open(tester);
    double shown(Finder of) => tester
        .widget<FadeTransition>(
          find.ancestor(of: of, matching: find.byType(FadeTransition)).first,
        )
        .opacity
        .value;

    await tester.tap(addTile());
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 60));
    // Halfway: both are there, the field coming in, the Add tile going out.
    expect(shown(onBring(find.byType(BringFieldTile))), inExclusiveRange(0, 1));
    expect(shown(addTile()), inExclusiveRange(0, 1));
    await tester.pumpAndSettle();
    expect(addTile(), findsNothing);

    FocusManager.instance.primaryFocus?.unfocus();
    // Focus leaves on this frame; the swap starts on the next.
    await tester.pump();
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 60));
    expect(shown(addTile()), inExclusiveRange(0, 1));
    expect(shown(onBring(find.byType(BringFieldTile))), inExclusiveRange(0, 1));
    await tester.pumpAndSettle();
    expect(field(), findsNothing);
  });

  testWidgets('with Reduce Motion on the Add tile opens the field and closes '
      'again with a fade and no slide', (tester) async {
    tester.platformDispatcher.accessibilityFeaturesTestValue =
        const FakeAccessibilityFeatures(disableAnimations: true);
    addTearDown(tester.platformDispatcher.clearAccessibilityFeaturesTestValue);
    final world = rolls();
    await world.pump(tester);
    await world.open(tester);
    final closed = tester.getSize(onBring(find.byType(AnimatedSize)));

    await tester.tap(addTile());
    await tester.pump();
    // The field's height is taken at once: nothing slides.
    await tester.pump(const Duration(milliseconds: 1));
    final opened = tester.getSize(onBring(find.byType(AnimatedSize)));
    expect(opened.height, greaterThan(closed.height));
    expect(tester.takeException(), isNull);
    await tester.pumpAndSettle();
    expect(tester.getSize(onBring(find.byType(AnimatedSize))), opened);
    expect(field(), findsOneWidget);

    FocusManager.instance.primaryFocus?.unfocus();
    await tester.pumpAndSettle();
    expect(addTile(), findsOneWidget);
    expect(tester.getSize(onBring(find.byType(AnimatedSize))), closed);
    expect(tester.takeException(), isNull);
  });

  testWidgets('a slow add keeps its words until it saves', (tester) async {
    final world = rolls();
    world.bring.holdAdds = Completer<void>();
    await world.pump(tester);
    await world.open(tester);
    await tester.tap(addTile());
    await tester.pumpAndSettle();
    await tester.enterText(field(), 'Pie');
    await pressReturn(tester);
    await tester.pump();
    // A second return while it saves sends nothing more.
    await pressReturn(tester);
    await tester.pump();
    expect(world.bring.adds, ['Pie']);
    expect(tester.widget<EditableText>(field()).controller.text, 'Pie');

    world.bring.holdAdds!.complete();
    await tester.pumpAndSettle();
    expect(rowLabels(tester), ['Rolls', 'Pie']);
    expect(tester.widget<EditableText>(field()).controller.text, isEmpty);
  });

  testWidgets('a name too long is said, and its words stay', (tester) async {
    final world = rolls();
    await world.pump(tester);
    await world.open(tester);
    await tester.tap(addTile());
    await tester.pumpAndSettle();
    world.bring.failNext = const BringFailure(BringProblem.badLabel);
    await tester.enterText(field(), 'Pie');
    await pressReturn(tester);
    await showToast(tester);
    expect(find.text(strings.bringBadLabel), findsOneWidget);
    expect(tester.widget<EditableText>(field()).controller.text, 'Pie');
    expect(rowLabels(tester), ['Rolls']);
  });

  testWidgets('an add that could not be saved sends again on Retry', (
    tester,
  ) async {
    final world = rolls();
    await world.pump(tester);
    await world.open(tester);
    await tester.tap(addTile());
    await tester.pumpAndSettle();
    world.bring.failNext = const BringFailure(BringProblem.unreachable);
    await tester.enterText(field(), 'Pie');
    await pressReturn(tester);
    await tester.pumpAndSettle();
    expect(find.text(strings.bringCouldntSave), findsOneWidget);

    await tester.tap(find.text(strings.toastRetry));
    await tester.pumpAndSettle();
    expect(world.bring.adds, ['Pie', 'Pie']);
    expect(rowLabels(tester), ['Rolls', 'Pie']);
    expect(tester.widget<EditableText>(field()).controller.text, isEmpty);
  });

  testWidgets('the field holds at most the longest name the list takes', (
    tester,
  ) async {
    final world = rolls();
    world.event.limits.bring = const BringLimits(
      labelMaxLength: 12,
      maxPerEvent: 30,
    );
    await world.pump(tester);
    await world.open(tester);
    await tester.tap(addTile());
    await tester.pumpAndSettle();
    await tester.enterText(field(), 'Sweet potato casserole');
    await tester.pump();
    expect(
      tester.widget<EditableText>(field()).controller.text,
      'Sweet potato',
    );
  });

  testWidgets('the Add tile goes once the list is full', (tester) async {
    final world = rolls();
    world.event.limits.bring = const BringLimits(
      labelMaxLength: 40,
      maxPerEvent: 2,
    );
    await world.pump(tester);
    await world.open(tester);
    await tester.tap(addTile());
    await tester.pumpAndSettle();
    await tester.enterText(field(), 'Pie');
    await pressReturn(tester);
    await tester.pumpAndSettle();
    expect(rowLabels(tester), ['Rolls', 'Pie']);
    expect(field(), findsNothing);
    expect(addTile(), findsNothing);
  });
}
