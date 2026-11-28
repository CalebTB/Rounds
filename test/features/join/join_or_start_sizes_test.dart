// Join or start a group holds on the smallest and the largest phone, at the
// default and the largest text: each board (MvpGroup, MvpGroupBadCode,
// MvpGroupNew), the longest lines it can show, the toast, and the keyboard
// up. Nothing is clipped, and the button can always be seen whole.
import 'package:flutter_test/flutter_test.dart';
import 'package:rounds/features/crew/crew_failure.dart';

import '../../support/app_harness.dart';
import '../../support/real_font.dart';
import '../../support/reachable.dart';
import 'join_or_start_test_world.dart';

/// The longest group name the server takes: 40 characters, mostly wide
/// letters.
/// A keyboard's height, about the phone's own with its suggestion bar.
const double keyboard = 300;

const longestName = 'Wednesday Night Mario Kart Champions WWW';

void main() {
  setUpAll(loadRoboto);

  for (final phone in [smallestPhone, largestPhone]) {
    for (final scale in [1.0, 2.0]) {
      final where = 'on the ${phone.name} at ${scale}x text';

      testWidgets('MvpGroup: nothing is clipped $where', (tester) async {
        await openJoin(tester, phone: phone, textScale: scale);
        for (final line in [
          strings.joinTitle,
          strings.joinNote,
          strings.joinCardTitle,
          strings.joinCardNote,
          strings.joinStartTitle,
          strings.joinStartNote,
        ]) {
          await expectReachable(tester, find.text(line), tappable: false);
        }
        await expectReachable(tester, codeField);
        await expectReachable(tester, groupNameField);
        await expectReachable(tester, mainButton, whole: true);
        expect(tester.takeException(), isNull);
      });

      testWidgets('MvpGroupBadCode, and the longest code error: nothing is '
          'clipped $where', (tester) async {
        final world = await openJoin(tester, phone: phone, textScale: scale);
        await typeInto(tester, codeField, '7Q2X');
        await tester.tap(mainButton);
        await tester.pumpAndSettle();
        await expectReachable(
          tester,
          under(codeField, strings.joinCodeNotFound),
          tappable: false,
        );

        world.crew.joinFailure = const CrewFailure(CrewProblem.alreadyInGroup);
        await tester.tap(mainButton);
        await tester.pumpAndSettle();
        await expectReachable(
          tester,
          under(codeField, strings.joinAlreadyInGroup),
          tappable: false,
        );
        await expectReachable(tester, mainButton, whole: true);
        expect(tester.takeException(), isNull);
      });

      testWidgets('MvpGroupNew with the longest name: the button wraps and '
          'nothing is clipped $where', (tester) async {
        await openJoin(tester, phone: phone, textScale: scale);
        await typeInto(tester, groupNameField, longestName);
        expect(textIn(tester, groupNameField), longestName);
        await expectReachable(tester, groupNameField);
        await expectReachable(tester, mainButton, whole: true);
        expect(buttonOf(tester).label, strings.joinCreateGroup(longestName));
        expect(tester.takeException(), isNull);
      });

      testWidgets('the out-of-reach toast with the longest name: nothing is '
          'clipped $where', (tester) async {
        final world = await openJoin(tester, phone: phone, textScale: scale);
        world.crew.startFailure = const CrewFailure(CrewProblem.unreachable);
        await typeInto(tester, groupNameField, longestName);
        await tester.tap(mainButton);
        await tester.pumpAndSettle();

        await expectReachable(
          tester,
          find.text(strings.joinStartFailed(longestName)),
          tappable: false,
        );
        await expectReachable(tester, find.text(strings.toastRetry));
        expect(tester.takeException(), isNull);
      });

      testWidgets('with the keyboard up, the button sits above it and the '
          'field shows $where', (tester) async {
        await openJoin(tester, phone: phone, textScale: scale);
        await tester.ensureVisible(groupNameField);
        await tester.pumpAndSettle();
        await tester.tap(groupNameField);
        // As on a phone: the keyboard covers the home indicator's inset.
        tester.view
          ..viewInsets = const FakeViewPadding(bottom: keyboard)
          ..padding = FakeViewPadding(top: phone.safeArea.top);
        await tester.pumpAndSettle();
        await typeInto(tester, groupNameField, 'The Usuals');
        await tester.pumpAndSettle();

        final keyboardTop = phone.size.height - keyboard;
        expect(
          tester.getRect(mainButton).bottom,
          lessThanOrEqualTo(keyboardTop),
        );
        await expectReachable(tester, mainButton, whole: true);
        await expectReachable(tester, groupNameField);
        expect(tester.takeException(), isNull);
      });
    }
  }
}
