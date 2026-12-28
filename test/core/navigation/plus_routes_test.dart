// Rounds+'s pages and their addresses (plus-1 Part G): the Buy screen over
// the tabs, and the pass page and Nudge voice under every way into Group
// settings, for its group, with back to it.
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';
import 'package:rounds/core/auth/stand_in/test_people.dart';
import 'package:rounds/core/navigation/app_routes.dart';
import 'package:rounds/core/widgets/widgets.dart';
import 'package:rounds/features/manage/manage_screen.dart';
import 'package:rounds/features/nudge_voice/nudge_voice_screen.dart';
import 'package:rounds/features/plus/buy/buy_screen.dart';
import 'package:rounds/features/plus/pass/group_pass.dart';
import 'package:rounds/features/plus/pass_page/pass_screen.dart';

import '../../support/app_harness.dart';
import '../../support/fake_auth.dart';
import '../../support/fake_group_limits_repository.dart';
import '../../support/fake_pass_repository.dart';

/// The harness' one group, The Usuals.
const _usuals = 'group-1';

void main() {
  Future<GoRouter> open(WidgetTester tester) async {
    // With Rounds+: the pass page is only for a group that has it, and
    // closes for one that doesn't. Nudge voice is only there with it too.
    await pumpApp(
      tester,
      auth: FakeAuth.signedInAs(testPeople.first),
      groupLimits: FakeGroupLimitsRepository(limits: fakePlusGroupLimits),
      passes: FakePassRepository()
        ..byGroup[_usuals] = const GroupPass(
          state: PassState.active,
          plan: PassPlan.yearly,
          renews: true,
        ),
    );
    return GoRouter.of(tester.element(find.byType(AppTabBar)));
  }

  final ways = <String, (String, String?)>{
    'Crew': (AppRoutes.crewManage, null),
    'Your profile': (AppRoutes.groupSettingsOn(AppRoutes.home), null),
    'Settings': (AppRoutes.groupSettingsOverSettingsOn(AppRoutes.events), null),
    'Your groups': (
      AppRoutes.youGroupManageOn(AppRoutes.home, _usuals),
      _usuals,
    ),
  };
  for (final MapEntry(key: way, value: (settings, groupId)) in ways.entries) {
    testWidgets('from Group settings under $way, the pass and Nudge voice open '
        'for its group, and back returns there', (tester) async {
      final router = await open(tester);
      router.go(settings);
      await tester.pumpAndSettle();
      expect(find.byType(ManageScreen).hitTestable(), findsOneWidget);

      router.push(AppRoutes.passOver(settings));
      await tester.pumpAndSettle();
      final pass = tester.widget<PassScreen>(find.byType(PassScreen));
      expect(pass.groupId, groupId);
      expect(find.byType(AppTabBar).hitTestable(), findsOneWidget);
      router.pop();
      await tester.pumpAndSettle();
      expect(find.byType(PassScreen), findsNothing);
      expect(find.byType(ManageScreen).hitTestable(), findsOneWidget);

      router.push(AppRoutes.nudgeVoiceOver(settings));
      await tester.pumpAndSettle();
      final voice = tester.widget<NudgeVoiceScreen>(
        find.byType(NudgeVoiceScreen),
      );
      expect(voice.groupId, groupId);
      router.pop();
      await tester.pumpAndSettle();
      expect(find.byType(ManageScreen).hitTestable(), findsOneWidget);
    });
  }

  testWidgets('the Buy screen rises over the tabs for its group, and leaves '
      'to where it was opened', (tester) async {
    final router = await open(tester);
    router.push(AppRoutes.plusBuy(_usuals));
    await tester.pumpAndSettle();
    expect(tester.widget<BuyScreen>(find.byType(BuyScreen)).groupId, _usuals);
    expect(find.byType(AppTabBar).hitTestable(), findsNothing);
    router.pop();
    await tester.pumpAndSettle();
    expect(find.byType(BuyScreen), findsNothing);
    expect(find.byType(AppTabBar).hitTestable(), findsOneWidget);
  });
}
