import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:rounds/core/theme/theme.dart';
import 'package:rounds/core/widgets/widgets.dart';

import 'harness.dart';

BoxDecoration cardDecoration(WidgetTester tester) =>
    tester
            .widget<DecoratedBox>(
              find
                  .descendant(
                    of: find.byType(AppCard),
                    matching: find.byType(DecoratedBox),
                  )
                  .first,
            )
            .decoration
        as BoxDecoration;

void main() {
  testWidgets('a card is surface with the outline edge and no shadow', (
    tester,
  ) async {
    await pumpComponent(tester, const AppCard(child: Text('Pizza night')));
    final decoration = cardDecoration(tester);
    expect(decoration.color, colors.surface);
    expect((decoration.border! as Border).top.color, colors.outline);
    expect(decoration.boxShadow, isNull);
    expect(decoration.borderRadius, BorderRadius.circular(AppRadii.radiusMd));
  });

  testWidgets('the hero card takes radius-lg', (tester) async {
    await pumpComponent(
      tester,
      const AppCard(kind: AppCardKind.hero, child: Text('Friendsgiving')),
    );
    expect(
      cardDecoration(tester).borderRadius,
      BorderRadius.circular(AppRadii.radiusLg),
    );
  });

  testWidgets('a tappable card is one target', (tester) async {
    var taps = 0;
    await pumpComponent(
      tester,
      AppCard(onTap: () => taps++, child: const Text('Pizza night')),
    );
    await tester.tap(find.text('Pizza night'));
    expect(taps, 1);
  });

  testWidgets('a section card has a headline and a quiet link', (tester) async {
    var opened = 0;
    await pumpComponent(
      tester,
      AppSectionCard(
        title: 'Who’s coming',
        linkLabel: 'See all',
        onLink: () => opened++,
        child: const Text('8 going'),
      ),
      width: smallPhone,
      textScale: largestText,
    );
    expect(inkOf(tester, 'Who’s coming'), colors.text);
    expect(inkOf(tester, 'See all'), colors.textMuted);
    await tester.tap(find.text('See all'));
    expect(opened, 1);
    expect(tester.takeException(), isNull);
  });
}
