// Rounds+ in Group settings and the pass page hold on the smallest, an
// everyday and the largest phone, at every text size: every word whole and
// in reach.
import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:rounds/features/plus/manage/manage_plus_row.dart';
import 'package:rounds/features/plus/pass/group_pass.dart';
import 'package:rounds/features/plus/pass_page/pass_view.dart';

import '../../../support/app_harness.dart';
import '../../../support/reachable.dart';
import '../../../support/real_font.dart';
import '../../app_icon/app_icon_kit.dart';
import '../manage/plus_row_kit.dart';

void main() {
  setUpAll(loadRoboto);

  /// Every line under [within] can be read, and none is broken.
  Future<void> expectWhole(WidgetTester tester, Type within) async {
    expectNoBrokenWords(tester, within: find.byType(within));
    final words = find.descendant(
      of: find.byType(within),
      matching: find.byType(Text),
    );
    for (var i = 0; i < words.evaluate().length; i++) {
      await expectReachable(tester, words.at(i), tappable: false);
    }
    expect(tester.takeException(), isNull);
  }

  for (final phone in [smallestPhone, everydayPhone, largestPhone]) {
    for (final scale in phoneTextScales) {
      final where = 'on the ${phone.name} at ${scale}x text';
      for (final (what, pass) in [
        ('on', passOf(sam, me: sam, state: PassState.grace)),
        ('ended', passOf(sam, me: sam, state: PassState.lapsed, until: since)),
      ]) {
        testWidgets('Group settings’ row, $what: whole $where', (tester) async {
          final plus = PlusPhone()..has(pass);
          await plus.openManage(tester, phone: phone, textScale: scale);
          await expectWhole(tester, ManagePlusRow);
        });
      }

      for (final (what, me, pass) in [
        ('its buyer’s', sam, passOf(sam, me: sam, state: PassState.grace)),
        (
          'a member’s, the buyer gone',
          alex,
          passOf(jordan, me: alex, renews: false, inGroup: false),
        ),
      ]) {
        testWidgets('the pass page, $what: whole $where', (tester) async {
          final plus = PlusPhone(me: me)..has(pass);
          await plus.openPass(
            tester,
            phone: phone,
            textScale: scale,
            overrides: appIconOn(
              FakePhoneAppIcon(),
              FakeAppIconRepository(groups: {plus.group}),
            ),
          );
          await expectWhole(tester, PassView);
        });
      }
    }
  }
}
