// Home's group card with friends in (MvpHomeNewJoined): the avatars lead
// "6 friends joined", beside them as the board draws it, and over them once
// the words' widest word would not fit beside the stack, so no word breaks.
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart' show Widget;
import 'package:rounds/core/setup/setup_gate.dart';
import 'package:rounds/core/theme/theme.dart';
import 'package:rounds/core/widgets/widgets.dart';
import 'package:rounds/features/crew/crew_group.dart';
import 'package:rounds/features/home/home_group_card.dart';
import 'package:rounds/features/home/new_group_progress.dart';

import '../../core/widgets/harness.dart';
import '../../support/app_harness.dart' show largestTextScale, strings;
import '../../support/reachable.dart';
import '../../support/real_font.dart';

/// "The Usuals" with six friends in.
final progress = NewGroupProgress(
  groupName: 'The Usuals',
  friends: [
    for (var i = 0; i < 6; i++)
      CrewMember(
        id: 'friend-$i',
        firstName: ['Jordan', 'Alex', 'Riley', 'Casey', 'Morgan', 'Taylor'][i],
        birthMonth: i + 1,
        birthDay: 9,
        role: CrewRole.member,
        joinedAt: DateTime(2026, 11, 1 + i),
        joinOrder: i + 2,
      ),
  ],
);

Finder joined() => find.text(strings.homeNewFriendsJoined(6));
Finder avatars() => find.byType(AppAvatarStack);

void main() {
  setUpAll(loadRoboto);

  for (final width in [smallPhone, 390.0, largePhone]) {
    testWidgets('at the default text the words sit beside the avatars, '
        'centred on them, as the board draws them, at $width wide', (
      tester,
    ) async {
      await pumpComponent(tester, _card(progress), width: width);
      final stack = tester.getRect(avatars());
      final words = tester.getRect(joined());
      expect(words.left, moreOrLessEquals(stack.right + AppSpacing.space2));
      expect(words.center.dy, moreOrLessEquals(stack.center.dy));
    });

    for (final scale in [largestText, largestTextScale]) {
      testWidgets('no word breaks beside the avatars at $width wide and '
          '${scale}x text', (tester) async {
        await pumpComponent(
          tester,
          _card(progress),
          width: width,
          textScale: scale,
        );
        expect(tester.takeException(), isNull);
        expectNoBrokenWords(tester, within: joined());
        final stack = tester.getRect(avatars());
        final words = tester.getRect(joined());
        if (words.top >= stack.bottom) {
          // Over them: the avatars at the words' start, space-1 above.
          expect(stack.left, moreOrLessEquals(words.left));
          expect(words.top - stack.bottom, moreOrLessEquals(AppSpacing.space1));
        } else {
          expect(words.left, greaterThan(stack.right));
        }
      });
    }
  }

  testWidgets('on the smallest phone at 2x the words go under the avatars', (
    tester,
  ) async {
    await pumpComponent(
      tester,
      _card(progress),
      width: smallPhone,
      textScale: largestText,
    );
    expect(
      tester.getRect(joined()).top,
      greaterThanOrEqualTo(tester.getRect(avatars()).bottom),
    );
  });
}

/// The card reads which group it is for its tile's tint (Sprint 16); here
/// it is no group, so the tile is lavender, as before.
Widget _card(NewGroupProgress progress) => ProviderScope(
  overrides: [currentGroupIdProvider.overrideWithValue(null)],
  child: HomeGroupCard(progress: progress),
);
