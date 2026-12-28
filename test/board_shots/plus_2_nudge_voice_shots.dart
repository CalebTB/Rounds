// Rounds+ piece 2 · Nudge voices: the Nudge voice row in the owner's Group
// settings, its page in each voice, and a pick that couldn't be saved. The
// pushes (V2NudgeVoicePushPlayful, V2NudgeVoicePushDry) are the phone's to
// draw, and V2NudgeVoiceWords is the list of words.
import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:rounds/features/nudge_voice/nudge_voice.dart';
import 'package:rounds/features/nudge_voice/nudge_voice_repository.dart';
import 'package:rounds/features/nudge_voice/nudge_voice_row.dart';

import '../features/manage/manage_test_kit.dart' show openManage;
import '../features/nudge_voice/nudge_voice_kit.dart';
import '../features/photos/album/album_test_kit.dart' show boardAlbum;
import '../features/plus/manage/plus_row_kit.dart' show passOf;
import '../support/fake_group_limits_repository.dart';
import 'board_shot.dart';
import 'board_world.dart';

/// Sam's app, The Usuals with Rounds+ that Sam bought, the boards' album
/// and its nudges in [voice].
Future<BoardWorld> _app(
  WidgetTester tester, {
  NudgeVoice voice = NudgeVoice.standard,
}) async {
  final world = BoardWorld()..groupLimits.limits = fakePlusGroupLimits;
  world.nudgeVoices.byGroup[world.groupId] = voice;
  world.passes.byGroup[world.groupId] = passOf(sam, me: sam);
  world.photos.albums = {world.groupId: boardAlbum};
  await world.pump(tester);
  return world;
}

/// The page over Group settings, on [voice].
Future<void> _page(
  WidgetTester tester, {
  NudgeVoice voice = NudgeVoice.standard,
}) async {
  await _app(tester, voice: voice);
  await openNudgeVoice(tester);
}

final plus2NudgeVoiceShots = [
  BoardShot(
    board: 'V2NudgeVoiceRow',
    dark: 'DarkV2NudgeVoiceRow',
    open: (tester) async {
      await _app(tester);
      await openManage(tester);
      // In view already today. It stays so when other rows join above it.
      await Scrollable.ensureVisible(
        tester.element(find.byType(NudgeVoiceRow)),
        alignment: 1,
      );
      await tester.pumpAndSettle();
    },
  ),
  BoardShot(
    board: 'V2NudgeVoice',
    dark: 'DarkV2NudgeVoice',
    open: (tester) => _page(tester),
  ),
  BoardShot(
    board: 'V2NudgeVoicePlayful',
    dark: 'DarkV2NudgeVoicePlayful',
    open: (tester) => _page(tester, voice: NudgeVoice.playful),
  ),
  BoardShot(
    board: 'V2NudgeVoiceDry',
    dark: 'DarkV2NudgeVoiceDry',
    open: (tester) => _page(tester, voice: NudgeVoice.dry),
  ),
  BoardShot(
    board: 'V2NudgeVoiceFailed',
    dark: 'DarkV2NudgeVoiceFailed',
    open: (tester) async {
      final world = await _app(tester);
      world.nudgeVoices.failure = const NudgeVoiceFailure(
        NudgeVoiceFailureKind.failed,
      );
      await openNudgeVoice(tester);
      await tapVoice(tester, NudgeVoice.playful);
    },
  ),
];
