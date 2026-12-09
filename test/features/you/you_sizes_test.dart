// Your profile (MvpYou) and Edit profile (MvpYouEdit) hold on the smallest,
// an everyday and the largest phone, at the default, twice and the largest
// text: every word readable and none broken, every button whole.
import 'package:flutter_test/flutter_test.dart';
import 'package:rounds/core/widgets/top_bar/top_bar_back.dart';
import 'package:rounds/core/widgets/widgets.dart';
import 'package:rounds/features/money/pay_links.dart';

import '../../support/app_harness.dart';
import '../../support/reachable.dart';
import '../../support/real_font.dart';
import 'you_test_kit.dart';

void main() {
  setUpAll(loadRoboto);

  for (final phone in [smallestPhone, everydayPhone, largestPhone]) {
    for (final scale in phoneTextScales) {
      final where = 'on the ${phone.name} at ${scale}x text';

      testWidgets('MvpYou: nothing is clipped $where', (tester) async {
        final world = await pumpYou(tester, phone: phone, textScale: scale);
        world.money.putPayLinks(
          jordan.id,
          const PayLinks(venmo: 'jordan', cashApp: 'jordan'),
        );
        await openYouFromHome(tester);
        expect(tester.takeException(), isNull);

        await expectReachable(tester, onYou(find.byType(TopBarBack)));
        await expectReachable(tester, editButton, whole: true);
        for (final words in [
          'Jordan',
          'In The Usuals',
          strings.memberBirthdayLabel,
          strings.youPayHeading.toUpperCase(),
          '@jordan',
          r'$jordan',
          strings.youPayNotAdded,
          'The Usuals',
          '7 members · Sam owns it',
          strings.yourGroupsTitle,
          strings.youSettings,
          strings.youSettingsDetail,
        ]) {
          // In one group, its name is also Your groups' subtitle.
          await expectReachable(tester, onYou(find.text(words)).first);
        }
        await expectReachable(
          tester,
          onYou(find.widgetWithText(AppButton, strings.youPayAdd)),
          whole: true,
        );
        expectNoBrokenWords(tester);
        expect(tester.takeException(), isNull);
      });

      testWidgets('MvpYouEdit: nothing is clipped $where', (tester) async {
        final world = await pumpYou(tester, phone: phone, textScale: scale);
        world.money.putPayLinks(jordan.id, const PayLinks(venmo: 'jordan'));
        await openEdit(tester);
        expect(tester.takeException(), isNull);

        await expectReachable(tester, onEdit(find.text(strings.topBarCancel)));
        await expectReachable(tester, saveButton);
        await expectReachable(
          tester,
          onEdit(find.bySemanticsLabel(strings.editProfilePhotoLabel)),
          whole: true,
        );
        for (final label in [
          strings.profileFirstNameLabel,
          strings.payLinksZelle,
        ]) {
          await expectReachable(
            tester,
            onEdit(find.widgetWithText(AppTextField, label)).first,
            whole: true,
          );
        }
        for (final words in [
          strings.profileYearNote,
          strings.editProfileRemindersTitle,
          strings.editProfileRemindersDetail,
          strings.youPayHeading.toUpperCase(),
          '@jordan',
          strings.editProfilePayNote,
        ]) {
          await expectReachable(tester, onEdit(find.text(words)));
        }
        await expectReachable(
          tester,
          onEdit(find.byType(AppSwitch)),
          whole: true,
        );
        expectNoBrokenWords(tester);
        expect(tester.takeException(), isNull);
      });
    }
  }
}
