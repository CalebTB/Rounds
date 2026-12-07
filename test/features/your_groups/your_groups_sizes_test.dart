// Your groups (V2YouGroups), Your profile's Your groups row (V2You) and
// Group settings' Mute this group (V2ManageMute) hold on the smallest and
// the largest phone at the largest text: every word readable and none
// broken, the switch whole.
import 'package:flutter_test/flutter_test.dart';
import 'package:rounds/core/navigation/app_routes.dart';
import 'package:rounds/core/widgets/top_bar/top_bar_back.dart';
import 'package:rounds/core/widgets/widgets.dart';
import 'package:rounds/features/manage/manage_mute_row.dart';
import 'package:rounds/features/manage/manage_screen.dart';
import 'package:rounds/features/you/you_screen.dart';
import 'package:rounds/features/your_groups/your_groups_screen.dart';

import '../../support/app_harness.dart';
import '../../support/reachable.dart';
import '../../support/real_font.dart';
import 'your_groups_test_kit.dart';

Finder on<T>(Finder finder) =>
    find.descendant(of: find.byType(T), matching: finder);

void main() {
  setUpAll(loadRoboto);

  for (final phone in [smallestPhone, largestPhone]) {
    final where = 'on the ${phone.name} at the largest text';

    testWidgets('V2YouGroups: nothing is clipped $where', (tester) async {
      final world = TwoGroups();
      world.groups.muted[sam.id] = {world.climbers};
      await world.pump(tester, phone: phone, textScale: largestTextScale);
      await goTo(tester, yourGroupsOnHome);
      expect(tester.takeException(), isNull);

      await expectReachable(
        tester,
        on<YourGroupsScreen>(find.byType(TopBarBack)),
      );
      for (final words in [
        strings.yourGroupsTitle,
        strings.yourGroupsIntro,
        'The Usuals',
        strings.youGroupLineYours(3),
        'Climbers',
        strings.youGroupLine(2, 'Jordan'),
        strings.yourGroupsMuted,
      ]) {
        await expectReachable(tester, on<YourGroupsScreen>(find.text(words)));
      }
      expectNoBrokenWords(tester);
      expect(tester.takeException(), isNull);
    });

    testWidgets('V2You: the Your groups row $where', (tester) async {
      final world = TwoGroups();
      await world.pump(tester, phone: phone, textScale: largestTextScale);
      await goTo(tester, AppRoutes.youOn(AppRoutes.home));
      expect(tester.takeException(), isNull);

      for (final words in [
        strings.yourGroupsIn(2),
        strings.yourGroupsTitle,
        'The Usuals and Climbers',
      ]) {
        await expectReachable(tester, on<YouScreen>(find.text(words)));
      }
      expectNoBrokenWords(tester);
      expect(tester.takeException(), isNull);
    });

    testWidgets('V2ManageMute: Mute this group $where', (tester) async {
      final world = TwoGroups();
      await world.pump(tester, phone: phone, textScale: largestTextScale);
      await goTo(tester, AppRoutes.groupSettingsOn(AppRoutes.home));
      expect(tester.takeException(), isNull);

      for (final words in [
        strings.manageMuteTitle,
        strings.manageMuteDetail('The Usuals'),
      ]) {
        await expectReachable(tester, on<ManageScreen>(find.text(words)));
      }
      await expectReachable(
        tester,
        on<ManageMuteRow>(find.byType(AppSwitch)),
        whole: true,
      );
      expectNoBrokenWords(tester);
      expect(tester.takeException(), isNull);
    });
  }
}
