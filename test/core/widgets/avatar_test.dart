import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:rounds/core/theme/theme.dart';
import 'package:rounds/core/widgets/widgets.dart';

import '../../theme/worn_theme.dart';
import 'harness.dart';

void main() {
  test('members get the five colours in rotation', () {
    expect(List.generate(7, AvatarColor.forJoinOrder), [
      AvatarColor.plum,
      AvatarColor.sunny,
      AvatarColor.mint,
      AvatarColor.coral,
      AvatarColor.lavender,
      AvatarColor.plum,
      AvatarColor.sunny,
    ]);
  });

  test('a person keeps one colour, the same on every call (Sprint 16)', () {
    const sam = '00000000-0000-4000-8000-000000000001';
    expect(AvatarColor.forPerson(sam), AvatarColor.forPerson(sam));
    // Pinned, so the colour can't change between phones or releases.
    expect(
      [
        for (var n = 1; n <= 7; n++)
          AvatarColor.forPerson('00000000-0000-4000-8000-00000000000$n'),
      ],
      [
        AvatarColor.mint,
        AvatarColor.coral,
        AvatarColor.lavender,
        AvatarColor.sky,
        AvatarColor.rose,
        AvatarColor.lime,
        AvatarColor.peach,
      ],
    );
  });

  test('ids reach every one of the fifteen colours', () {
    final seen = {
      for (var n = 0; n < 200; n++)
        AvatarColor.forPerson('person-$n-${n * 7919}'),
    };
    expect(seen, AvatarColor.values.toSet());
  });

  test('each colour pairs with its on-colour', () {
    const c = AppColors.light;
    expect(AvatarColor.plum.ink(c), c.onPlum);
    expect(AvatarColor.sunny.ink(c), c.onSunny);
    expect(AvatarColor.mint.ink(c), c.onMint);
    expect(AvatarColor.coral.ink(c), c.onMemberCoral);
    expect(AvatarColor.lavender.ink(c), c.onMemberLavender);
  });

  test('plum, coral and lavender faces take the member colours, not the '
      'brand\'s (themes-1, Part A)', () {
    const c = AppColors.light;
    expect(AvatarColor.plum.ground(c), c.memberPlum);
    expect(AvatarColor.coral.ground(c), c.memberCoral);
    expect(AvatarColor.lavender.ground(c), c.memberLavender);
  });

  testWidgets('a plum face stays the original plum when the group wears a '
      'theme', (tester) async {
    await pumpComponent(
      tester,
      wearing(
        colors,
        child: const Align(
          alignment: AlignmentDirectional.centerStart,
          child: AppAvatar(name: 'Jordan', color: AvatarColor.plum),
        ),
      ),
    );
    expect(paintedIn(colors.memberPlum), findsOneWidget);
    expect(paintedIn(wornTheme(colors).plum), findsNothing);
    expect(inkOf(tester, 'J'), colors.onPlum);
  });

  testWidgets('an avatar is the first initial on its colour', (tester) async {
    await pumpComponent(
      tester,
      const Align(
        alignment: AlignmentDirectional.centerStart,
        child: AppAvatar(name: 'priya', color: AvatarColor.sunny),
      ),
    );
    expect(find.text('P'), findsOneWidget);
    expect(inkOf(tester, 'P'), colors.onSunny);
    expect(paintedIn(colors.sunny), findsOneWidget);
    expect(tester.getSize(find.byType(AppAvatar)).width, AppSizes.avatarSm);
  });

  testWidgets('a lone avatar that opens a profile has a tap-min target', (
    tester,
  ) async {
    var opened = 0;
    await pumpComponent(
      tester,
      Align(
        alignment: AlignmentDirectional.centerStart,
        child: AppAvatar(
          name: 'Sam',
          color: AvatarColor.mint,
          onTap: () => opened++,
        ),
      ),
    );
    expect(find.bySemanticsLabel('Sam'), findsOneWidget);
    expect(
      tester.getSize(find.byType(AppAvatar)).height,
      greaterThanOrEqualTo(AppSizes.tapMin),
    );
    await tester.tap(find.byType(AppAvatar));
    expect(opened, 1);
  });

  testWidgets('a stack shows four and folds the rest into +N', (tester) async {
    const names = ['Jordan', 'Priya', 'Sam', 'Marcus', 'Alex', 'Robin'];
    await pumpComponent(
      tester,
      Align(
        alignment: AlignmentDirectional.centerStart,
        child: AppAvatarStack(
          semanticLabel: '6 going',
          people: [
            for (var i = 0; i < names.length; i++)
              (
                name: names[i],
                color: AvatarColor.forJoinOrder(i),
                photo: null,
                id: null,
              ),
          ],
        ),
      ),
    );
    expect(find.byType(AppAvatar), findsNWidgets(4));
    expect(find.text('+2'), findsOneWidget);
    expect(find.bySemanticsLabel('6 going'), findsOneWidget);
    // Overlapping by space-2, the stack is narrower than its circles.
    expect(
      tester.getSize(find.byType(AppAvatarStack)).width,
      5 * AppSizes.avatarSm - 4 * AppSpacing.space2,
    );
  });
}
