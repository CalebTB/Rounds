// The invite link holds on the smallest and the largest phone at the
// default, twice and the largest text size: nothing overflows, no word is
// broken, and every button can be reached and tapped.
import 'package:flutter_test/flutter_test.dart';
import 'package:rounds/core/config/app_config.dart';
import 'package:rounds/core/setup/setup_stage.dart';
import 'package:rounds/core/widgets/widgets.dart';
import 'package:rounds/features/invite/invite_preview.dart';

import '../../support/app_harness.dart';
import '../../support/reachable.dart';
import 'invite_link_kit.dart';

Finder button(String label) => find.widgetWithText(AppButton, label);

void main() {
  for (final phone in [smallestPhone, largestPhone]) {
    for (final scale in phoneTextScales) {
      final at = '${phone.name} at ${scale}x';

      testWidgets('the invite and its sheet, $at', (tester) async {
        final world = InviteWorld(terms: Uri.parse('https://rounds.example'));
        await pumpInvite(tester, world, phone: phone, textScale: scale);
        expect(tester.takeException(), isNull);
        await expectReachable(tester, find.text('The Usuals'));
        await expectReachable(tester, find.text('Friendsgiving'));
        await expectReachable(tester, button('Join The Usuals'), whole: true);
        await tester.tap(button('Join The Usuals'));
        await tester.pumpAndSettle();
        expect(tester.takeException(), isNull);
        await expectReachable(
          tester,
          button('Continue with email'),
          whole: true,
        );
        await expectReachable(
          tester,
          find.textContaining('By continuing', findRichText: true),
        );
      });

      testWidgets('expired, $at', (tester) async {
        await pumpInvite(
          tester,
          InviteWorld(preview: const InviteExpired(inviterName: 'Jordan')),
          phone: phone,
          textScale: scale,
        );
        expect(tester.takeException(), isNull);
        await expectReachable(tester, button('Enter a code'), whole: true);
        await expectReachable(
          tester,
          button(strings.invitePreviewGoToApp(AppConfig.appName)),
          whole: true,
        );
      });

      // Since Sprint 16 another group's invite offers to join it too
      // (V2InviteJoin), where Sprint 13 said one group at a time.
      testWidgets('already in another group: Join it too, $at', (tester) async {
        await pumpInvite(
          tester,
          InviteWorld(
            person: taylor,
            stage: SetupStage.ready,
            groupId: otherId,
          ),
          phone: phone,
          textScale: scale,
        );
        expect(tester.takeException(), isNull);
        await expectReachable(
          tester,
          find.text(strings.inviteJoinMessage('Jordan', 8, 'Book Club')),
        );
        await expectReachable(tester, button('Join The Usuals'), whole: true);
        await expectReachable(
          tester,
          button(strings.inviteJoinNotNow),
          whole: true,
        );
      });
    }
  }
}
