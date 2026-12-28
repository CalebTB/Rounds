// The Nudge voice row in Group settings (V2NudgeVoiceRow; plus-2, Builds 3):
// right under Nudges, with the voice's name, for the owner of a group with
// Rounds+ and nobody else. A free group's owner and a member never see it,
// and it comes and goes by itself with Rounds+.
import 'package:flutter/widgets.dart' show CustomScrollView, Offset;
import 'package:flutter_test/flutter_test.dart';
import 'package:rounds/core/auth/stand_in/test_people.dart';
import 'package:rounds/core/widgets/widgets.dart';
import 'package:rounds/features/manage/manage_leave_row.dart';
import 'package:rounds/features/manage/manage_nudges_row.dart';
import 'package:rounds/features/nudge_voice/nudge_voice.dart';
import 'package:rounds/features/nudge_voice/nudge_voice_repository.dart';
import 'package:rounds/features/nudge_voice/nudge_voice_row.dart';
import 'package:rounds/features/nudge_voice/nudge_voice_screen.dart';

import '../../board_shots/board_world.dart' show BoardWorld;
import '../../support/app_harness.dart';
import '../../support/fake_group_limits_repository.dart';
import '../manage/manage_test_kit.dart';
import 'nudge_voice_kit.dart';

void main() {
  Future<BoardWorld> open(
    WidgetTester tester, {
    TestPerson? me,
    bool plus = true,
    NudgeVoice voice = NudgeVoice.standard,
    NudgeVoiceFailure? readFailure,
  }) async {
    final world = BoardWorld(me: me);
    if (plus) world.groupLimits.limits = fakePlusGroupLimits;
    world.nudgeVoices
      ..byGroup[world.groupId] = voice
      ..readFailure = readFailure;
    await world.pump(tester);
    await openManage(tester);
    return world;
  }

  Finder row() => manageRow('Nudge voice');
  Finder inRow(String words) =>
      find.descendant(of: row(), matching: find.text(words));

  testWidgets('the owner of a group with Rounds+ has it right under Nudges, '
      'with the voice\'s name, and it opens the page', (tester) async {
    await open(tester, voice: NudgeVoice.playful);
    expect(inRow('How nudges sound.'), findsOneWidget);
    expect(inRow('Playful'), findsOneWidget);
    final top = tester.getTopLeft(row()).dy;
    expect(
      top,
      greaterThanOrEqualTo(
        tester.getBottomLeft(onManage(find.byType(ManageNudgesRow))).dy,
      ),
    );
    expect(
      tester.getBottomLeft(row()).dy,
      lessThanOrEqualTo(
        tester.getTopLeft(find.byType(ManageLeaveRow).first).dy,
      ),
    );

    await tapAndSettle(tester, row());
    expect(find.byType(NudgeVoiceScreen), findsOneWidget);
    expect(topBarText('Group settings'), findsOneWidget);
    expect(checkOf(tester, NudgeVoice.playful), 1);
  });

  testWidgets('a pick shows on the row when back', (tester) async {
    await open(tester);
    expect(inRow('Standard'), findsOneWidget);
    await tapAndSettle(tester, row());
    await tapVoice(tester, NudgeVoice.dry);
    await tester.tap(topBarText('Group settings'));
    await tester.pumpAndSettle();
    expect(find.byType(NudgeVoiceScreen), findsNothing);
    expect(inRow('Dry'), findsOneWidget);
  });

  testWidgets('a free group\'s owner doesn\'t see it, and its voice is never '
      'asked for', (tester) async {
    final world = await open(tester, plus: false);
    expect(row(), findsNothing);
    expect(tester.getSize(find.byType(NudgeVoiceRow)).height, 0);
    expect(world.nudgeVoices.reads, isEmpty);
  });

  testWidgets('a member of a group with Rounds+ doesn\'t see it', (
    tester,
  ) async {
    final world = await open(tester, me: jordan);
    expect(onManage(find.byType(ManageNudgesRow)), findsOneWidget);
    expect(find.byType(NudgeVoiceRow), findsNothing);
    expect(world.nudgeVoices.reads, isEmpty);
  });

  testWidgets('it comes as Rounds+ starts and goes as it ends, and the pick '
      'is there again when it comes back', (tester) async {
    final world = await open(tester, plus: false, voice: NudgeVoice.dry);
    expect(row(), findsNothing);

    world.groupLimits.change(world.groupId, fakePlusGroupLimits);
    await tester.pumpAndSettle();
    expect(inRow('Dry'), findsOneWidget);

    world.groupLimits.change(world.groupId, fakeFreeGroupLimits);
    await tester.pump();
    await tester.pump();
    // Folding away, it keeps its words.
    expect(inRow('Dry'), findsOneWidget);
    await tester.pumpAndSettle();
    expect(row(), findsNothing);

    world.groupLimits.change(world.groupId, fakePlusGroupLimits);
    await tester.pumpAndSettle();
    expect(inRow('Dry'), findsOneWidget);
  });

  testWidgets('it still comes, with no name, when the voice can\'t be read', (
    tester,
  ) async {
    await open(
      tester,
      readFailure: const NudgeVoiceFailure(NudgeVoiceFailureKind.failed),
    );
    expect(row(), findsOneWidget);
    expect(
      find.descendant(of: row(), matching: find.byType(AppRowValue)),
      findsNothing,
    );
  });

  testWidgets('a pull down on Group settings reads the voice again', (
    tester,
  ) async {
    final world = await open(
      tester,
      voice: NudgeVoice.dry,
      readFailure: const NudgeVoiceFailure(NudgeVoiceFailureKind.failed),
    );
    expect(inRow('Dry'), findsNothing);

    world.nudgeVoices.readFailure = null;
    await tester.fling(
      onManage(find.byType(CustomScrollView)).first,
      const Offset(0, 400),
      1000,
    );
    await tester.pumpAndSettle();
    expect(inRow('Dry'), findsOneWidget);
  });
}
