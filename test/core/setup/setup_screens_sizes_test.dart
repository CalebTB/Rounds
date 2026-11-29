// The setup places hold on the smallest and the largest phone, at the
// default and the largest text: the waiting place's error state, and the
// setup steps' top bar.
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';
import 'package:rounds/core/auth/stand_in/test_people.dart';
import 'package:rounds/core/navigation/app_routes.dart';
import 'package:rounds/core/widgets/top_bar/top_bar_back_arrow.dart';
import 'package:rounds/core/widgets/widgets.dart';

import '../../support/app_harness.dart';
import '../../support/fake_auth.dart';
import '../../support/fake_crew_repository.dart';
import '../../support/fake_profile_repository.dart';
import '../../support/real_font.dart';
import '../../support/reachable.dart';

void main() {
  setUpAll(loadRoboto);
  final taylor = testPeople[6];

  for (final phone in [smallestPhone, largestPhone]) {
    for (final scale in phoneTextScales) {
      final where = 'on the ${phone.name} at ${scale}x text';

      testWidgets(
        'the waiting place\'s error state: nothing is clipped $where',
        (tester) async {
          await pumpApp(
            tester,
            auth: FakeAuth.signedInAs(taylor),
            profiles: FakeProfileRepository()
              ..lookUpError = Exception('offline'),
            phone: phone,
            textScale: scale,
          );
          expect(tester.takeException(), isNull);
          await expectReachable(tester, find.text(strings.setupFailedTitle));
          await expectReachable(tester, find.text(strings.setupFailedMessage));
          await expectReachable(tester, find.byType(AppButton), whole: true);
          expectNoBrokenWords(tester);
        },
      );

      testWidgets('the setup steps: nothing is clipped $where', (tester) async {
        final auth = FakeAuth.signedInAs(taylor);
        final profiles = FakeProfileRepository(withProfile: [taylor.id]);
        await pumpApp(
          tester,
          auth: auth,
          profiles: profiles,
          crew: FakeCrewRepository(caller: () => auth.current?.id),
          phone: phone,
          textScale: scale,
        );
        await expectReachable(tester, find.byType(StepDots), tappable: false);
        await expectReachable(tester, find.text(strings.joinTitle));
        expectNoBrokenWords(tester);

        GoRouter.of(
          tester.element(find.text(strings.joinTitle)),
        ).go(AppRoutes.joinAfterProfile);
        await tester.pumpAndSettle();
        await expectReachable(tester, find.byType(TopBarBackArrow));
        await expectReachable(tester, find.byType(StepDots), tappable: false);
        expectNoBrokenWords(tester);
        expect(tester.takeException(), isNull);
      });
    }
  }
}
