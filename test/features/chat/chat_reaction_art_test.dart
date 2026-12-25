// Themes piece 1, Part A (Builds 1): the heart keeps the original coral
// whatever theme a group wears. Love's fill is `member-coral`, not the
// brand's `coral`, which a theme changes.
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:rounds/core/theme/theme.dart';
import 'package:rounds/features/chat/chat_reaction.dart';
import 'package:rounds/features/chat/chat_reaction_art.dart';

import '../../core/widgets/harness.dart';
import '../../theme/worn_theme.dart';

/// The drawing inside the one [ChatReactionArt] on screen.
Finder _drawing() => find.descendant(
  of: find.byType(ChatReactionArt),
  matching: find.byType(CustomPaint),
);

Widget _love() => const Align(
  alignment: AlignmentDirectional.centerStart,
  child: ChatReactionArt(ChatReaction.love, size: ChatReactionAmounts.holdArt),
);

void main() {
  testWidgets('the heart is filled with member-coral and outlined in '
      'on-sunny', (tester) async {
    await pumpComponent(tester, _love());
    expect(
      _drawing(),
      paints
        ..path(color: colors.memberCoral, style: PaintingStyle.fill)
        ..path(color: colors.onSunny, style: PaintingStyle.stroke),
    );
  });

  testWidgets('the heart stays the original coral when the group wears a '
      'theme', (tester) async {
    await pumpComponent(tester, wearing(colors, child: _love()));
    final worn = wornTheme(colors);
    expect(worn.coral, isNot(colors.coral));
    expect(
      _drawing(),
      paints..path(color: colors.coral, style: PaintingStyle.fill),
    );
    expect(
      _drawing(),
      isNot(paints..path(color: worn.coral, style: PaintingStyle.fill)),
    );
  });
}
