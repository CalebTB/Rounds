// Nudge voice (V2NudgeVoice) and its
// row (V2NudgeVoiceRow) on the smallest and largest phones, at 1x, 2x and
// the largest text: everything can be reached and read, and no word breaks.
import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:rounds/core/widgets/top_bar/top_bar_back.dart';
import 'package:rounds/features/app_icon/app_icon_mark.dart';
import 'package:rounds/features/manage/manage_screen.dart';
import 'package:rounds/features/nudge_voice/nudge_voice.dart';
import 'package:rounds/features/nudge_voice/nudge_voice_screen.dart';

import '../../board_shots/board_world.dart' show BoardWorld;
import '../../support/app_harness.dart';
import '../../support/fake_group_limits_repository.dart';
import '../../support/reachable.dart';
import '../../support/real_font.dart';
import '../manage/manage_test_kit.dart' show manageRow, openManage;
import 'nudge_voice_kit.dart';

void main() {
  setUpAll(loadRoboto);

  for (final phone in [smallestPhone, largestPhone]) {
    for (final scale in phoneTextScales) {
      final where = 'on the ${phone.name} at ${scale}x text';

      Future<void> open(WidgetTester tester) async {
        final world = BoardWorld()..groupLimits.limits = fakePlusGroupLimits;
        await world.pump(tester, phone: phone, textScale: scale);
      }

      testWidgets('V2NudgeVoice: nothing is clipped $where', (tester) async {
        await open(tester);
        await openNudgeVoice(tester);
        expect(tester.takeException(), isNull);

        await expectReachable(
          tester,
          onNudgeVoice(find.byType(TopBarBack)),
          whole: true,
        );
        for (var i = 0; i < 3; i++) {
          final sample = samples().at(i);
          await expectReachable(
            tester,
            find.descendant(of: sample, matching: find.text('Game night')),
          );
          await expectReachable(
            tester,
            find.descendant(
              of: sample,
              matching: find.text(sampleSentences(tester)[i]),
            ),
          );
        }
        for (final voice in NudgeVoice.values) {
          for (final words in [voice.label(strings), voice.detail(strings)]) {
            await expectReachable(tester, onNudgeVoice(find.text(words)));
          }
          await expectReachable(
            tester,
            find.descendant(
              of: voiceRow(voice),
              matching: find.byType(AppIconMark),
            ),
            whole: true,
          );
        }
        await expectReachable(
          tester,
          onNudgeVoice(find.text(strings.nudgeVoiceFoot('The Usuals'))),
        );
        expectNoBrokenWords(tester, within: find.byType(NudgeVoiceScreen));
      });

      testWidgets('V2NudgeVoiceRow: the row is whole $where', (tester) async {
        await open(tester);
        await openManage(tester);
        await tester.scrollUntilVisible(
          manageRow('Nudge voice'),
          phone.size.height / 4,
          scrollable: find
              .descendant(
                of: find.byType(ManageScreen),
                matching: find.byType(Scrollable),
              )
              .first,
        );
        for (final words in ['Nudge voice', 'How nudges sound.', 'Standard']) {
          await expectReachable(
            tester,
            find.descendant(
              of: manageRow('Nudge voice'),
              matching: find.text(words),
            ),
          );
        }
        expectNoBrokenWords(tester, within: manageRow('Nudge voice'));
        expect(tester.takeException(), isNull);
      });
    }
  }
}
