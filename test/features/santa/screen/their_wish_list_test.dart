// Your match's wish list rising in as the card turns (Motion 8, "Wish list
// items rise in", Settle, 60 ms apart; `sRise` 12 px over 400 ms): the
// title and note first, then each link tile in order, a durationStagger
// apart, each up space-3 over durationBase. With Reduce Motion on they are
// simply there. A name that can't be read is "Their wish list".
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:rounds/core/theme/theme.dart';
import 'package:rounds/core/widgets/widgets.dart';
import 'package:rounds/features/santa/models/wish_list.dart';
import 'package:rounds/features/santa/screen/their_wish_list.dart';

import '../../../core/widgets/harness.dart';
import '../../../support/app_harness.dart' show strings;

const _wish = WishList(
  note: 'Hot sauce sampler',
  links: [
    WishLink(url: 'https://example.org/sauce', name: 'Hot sauce set'),
    WishLink(url: 'https://example.org/beans', name: 'Coffee beans'),
  ],
);

Future<void> _pump(
  WidgetTester tester, {
  String? name = 'Sam',
  bool reduceMotion = false,
}) => pumpComponent(
  tester,
  ProviderScope(
    child: TheirWishList(name: name, wish: _wish, revealed: true),
  ),
  reduceMotion: reduceMotion,
);

/// The rise around [text]: its opacity and how far below its place it is.
({double opacity, double drop}) _rise(WidgetTester tester, String text) {
  final rise = find.ancestor(
    of: find.text(text),
    matching: find.byType(RiseIn),
  );
  final opacity = tester
      .widget<Opacity>(
        find.descendant(of: rise.first, matching: find.byType(Opacity)).first,
      )
      .opacity;
  final drop = tester
      .widget<Transform>(
        find.descendant(of: rise.first, matching: find.byType(Transform)).first,
      )
      .transform
      .getTranslation()
      .y;
  return (opacity: opacity, drop: drop);
}

void main() {
  testWidgets('each part rises on its own, in order, space-3 over '
      'durationBase', (tester) async {
    await _pump(tester);
    final rises = tester.widgetList<RiseIn>(find.byType(RiseIn)).toList();
    expect([for (final r in rises) r.order], [0, 1, 2]);
    for (final r in rises) {
      expect(r.distance, AppSpacing.space3);
      expect(r.length, AppDurations.durationBase);
    }
    expect(_rise(tester, 'Hot sauce sampler').drop, AppSpacing.space3);

    // The note has started; the tiles are still waiting their turn.
    await tester.pump(AppDurations.durationFast);
    await tester.pump(AppDurations.durationStagger ~/ 2);
    final note = _rise(tester, 'Hot sauce sampler');
    expect(note.opacity, greaterThan(0));
    expect(note.drop, inExclusiveRange(0, AppSpacing.space3));
    expect(_rise(tester, 'Hot sauce set').opacity, 0);
    expect(_rise(tester, 'Coffee beans').opacity, 0);

    // A stagger on, the first tile has started and the second hasn't.
    await tester.pump(AppDurations.durationStagger);
    expect(_rise(tester, 'Hot sauce set').opacity, greaterThan(0));
    expect(_rise(tester, 'Coffee beans').opacity, 0);
    expect(
      _rise(tester, 'Hot sauce sampler').opacity,
      greaterThan(_rise(tester, 'Hot sauce set').opacity),
    );

    await tester.pumpAndSettle();
    for (final text in ['Hot sauce sampler', 'Hot sauce set', 'Coffee beans']) {
      expect(_rise(tester, text), (opacity: 1.0, drop: 0.0));
    }
  });

  testWidgets('with Reduce Motion on, every part is simply there', (
    tester,
  ) async {
    await _pump(tester, reduceMotion: true);
    for (final text in ['Hot sauce sampler', 'Hot sauce set', 'Coffee beans']) {
      expect(_rise(tester, text), (opacity: 1.0, drop: 0.0));
    }
  });

  testWidgets('a name that can\'t be read is "Their wish list"', (
    tester,
  ) async {
    await _pump(tester, name: null);
    await tester.pumpAndSettle();
    expect(find.text(strings.santaTheirWishList.toUpperCase()), findsOneWidget);
    expect(
      find.text(
        strings.santaNamedWishList(strings.santaSomeoneWhoLeft).toUpperCase(),
      ),
      findsNothing,
    );
  });
}
