// The bring list holds on the smallest phone at the largest text size, and
// on the largest phone: each of its boards' states, the open Add field,
// the skeleton and the error state.
import 'dart:async';

import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:rounds/core/theme/theme.dart';
import 'package:rounds/core/widgets/widgets.dart';
import 'package:rounds/features/bring/data/bring_failure.dart';
import 'package:rounds/features/bring/screen/bring_skeleton.dart';

import '../../support/app_harness.dart';
import 'bring_screen_kit.dart';

void main() {
  /// Each state, as a world to open.
  final states = <String, BringWorld Function()>{
    'a friend': () => BringWorld(alex)
      ..bring.put('Sweet potato casserole', by: sam, claimedBy: jordan)
      ..bring.put('Rolls', by: sam)
      ..bring.put('Drinks', by: alex),
    'the host': () => BringWorld(sam)
      ..bring.put('Turkey', by: sam, claimedBy: jordan)
      ..bring.put('Rolls', by: alex),
    'you claimed one': () => BringWorld(alex)
      ..bring.put('Cranberry sauce, homemade', by: sam, claimedBy: alex)
      ..bring.put('Rolls', by: sam),
    'an empty list': () => BringWorld(alex),
  };

  for (final phone in [smallestPhone, largestPhone]) {
    final textScale = phone == smallestPhone ? largestTextScale : 1.0;
    group('${phone.name} at $textScale times the text', () {
      for (final state in states.entries) {
        testWidgets(state.key, (tester) async {
          final world = state.value();
          await world.pump(tester, phone: phone, textScale: textScale);
          await world.open(tester);
          expect(tester.takeException(), isNull);
        });
      }

      testWidgets('with the Add field open', (tester) async {
        final world = states['a friend']!();
        await world.pump(tester, phone: phone, textScale: textScale);
        await world.open(tester);
        await tester.ensureVisible(onBring(find.byType(AppAddTile)));
        await tester.pumpAndSettle();
        await tester.tap(onBring(find.byType(AppAddTile)));
        await tester.pumpAndSettle();
        await tester.enterText(
          onBring(find.byType(EditableText)),
          'A very long thing to bring along',
        );
        await tester.pumpAndSettle();
        expect(tester.takeException(), isNull);
      });

      testWidgets('loading', (tester) async {
        final world = states['a friend']!();
        world.bring.holdLoads = Completer<void>();
        await world.pump(tester, phone: phone, textScale: textScale);
        await world.open(tester, settle: false);
        await tester.pump(LoadingTiming.quietFor);
        await tester.pump(LoadingTiming.quietFor);
        expect(onBring(find.byType(BringSkeleton)), findsOneWidget);
        expect(tester.takeException(), isNull);
        world.bring.holdLoads!.complete();
        await tester.pumpAndSettle();
      });

      testWidgets('could not load', (tester) async {
        final world = states['a friend']!();
        world.bring.loadFailure = const BringFailure(BringProblem.unreachable);
        await world.pump(tester, phone: phone, textScale: textScale);
        await world.open(tester);
        expect(onBring(find.text(strings.bringLoadFailedTitle)), findsOne);
        expect(tester.takeException(), isNull);
      });
    });
  }
}
