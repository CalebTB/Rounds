// Nudge voice (V2NudgeVoice and its states; plus-2, Builds 4): three samples
// in the group's voice, a tap that picks and saves at once, a pick that
// couldn't be saved going back with a toast, and the page leaving by itself
// once the voice is no longer this person's to pick.
import 'dart:async';

import 'package:flutter_test/flutter_test.dart';
import 'package:rounds/core/widgets/widgets.dart';
import 'package:rounds/features/manage/manage_screen.dart';
import 'package:rounds/features/nudge_voice/nudge_voice.dart';
import 'package:rounds/features/nudge_voice/nudge_voice_repository.dart';
import 'package:rounds/features/nudge_voice/nudge_voice_screen.dart';
import 'package:rounds/features/nudge_voice/nudge_voice_skeleton.dart';

import '../../board_shots/board_world.dart';
import '../../support/app_harness.dart';
import '../../support/fake_group_limits_repository.dart';
import 'nudge_voice_kit.dart';

const _failed = NudgeVoiceFailure(NudgeVoiceFailureKind.failed);
const _failedWords = 'Couldn’t change the voice. Try again.';

const _standard = [
  'Sam is checking who’s in. Are you going?',
  'Sam sent a reminder about your share. Open Rounds to see it.',
  'Ice still needs someone. Can you bring it?',
];
const _playful = [
  'Sam is saving you a spot. Are you in?',
  'Sam’s wallet says hi. Your share is in Rounds.',
  'Ice is looking for a ride. Can you bring it?',
];
const _dry = [
  'Sam needs a number. Are you one of them?',
  'Your share hasn’t paid itself. It’s in Rounds.',
  'Ice: still nobody. Can you bring it?',
];

void main() {
  Future<BoardWorld> open(
    WidgetTester tester, {
    NudgeVoice voice = NudgeVoice.standard,
    NudgeVoiceFailure? readFailure,
  }) async {
    final world = BoardWorld()..groupLimits.limits = fakePlusGroupLimits;
    world.nudgeVoices
      ..byGroup[world.groupId] = voice
      ..readFailure = readFailure;
    await world.pump(tester);
    await openNudgeVoice(tester);
    return world;
  }

  void expectOn(WidgetTester tester, NudgeVoice voice) {
    for (final each in NudgeVoice.values) {
      expect(checkOf(tester, each), each == voice ? 1 : 0, reason: each.name);
    }
  }

  testWidgets('it says what it is for, and shows the voice the group has', (
    tester,
  ) async {
    await open(tester, voice: NudgeVoice.dry);
    expect(onNudgeVoice(find.text('Nudge voice')), findsOneWidget);
    expect(
      onNudgeVoice(find.text('How Rounds words its nudges in The Usuals.')),
      findsOneWidget,
    );
    expect(
      onNudgeVoice(
        find.text(
          'Everyone in The Usuals gets nudges this way. Only the owner can '
          'change it.',
        ),
      ),
      findsOneWidget,
    );
    for (final words in [
      'Standard',
      'The words you know',
      'Playful',
      'A little silly',
      'Dry',
      'Straight to the point',
    ]) {
      expect(onNudgeVoice(find.text(words)), findsOneWidget, reason: words);
    }
    expectOn(tester, NudgeVoice.dry);
    expect(sampleSentences(tester), _dry);
  });

  testWidgets('a tap picks: the check and the samples change and it saves '
      'once', (tester) async {
    final world = await open(tester);
    expect(sampleSentences(tester), _standard);

    await tapVoice(tester, NudgeVoice.playful);
    expectOn(tester, NudgeVoice.playful);
    expect(sampleSentences(tester), _playful);
    expect(world.nudgeVoices.picks, [
      (groupId: world.groupId, voice: NudgeVoice.playful),
    ]);
    expect(find.text(_failedWords), findsNothing);

    // The one that is on already saves nothing.
    await tapVoice(tester, NudgeVoice.playful);
    expect(world.nudgeVoices.picks, hasLength(1));

    await tapVoice(tester, NudgeVoice.standard);
    expect(sampleSentences(tester), _standard);
    expect(world.nudgeVoices.byGroup[world.groupId], NudgeVoice.standard);
  });

  testWidgets('a pick that couldn\'t be saved goes back with a toast, and '
      'Retry saves it', (tester) async {
    final world = await open(tester, voice: NudgeVoice.dry);
    world.nudgeVoices.failure = _failed;
    await tapVoice(tester, NudgeVoice.playful);
    expectOn(tester, NudgeVoice.dry);
    expect(sampleSentences(tester), _dry);
    expect(find.text(_failedWords), findsOneWidget);
    expect(find.byType(NudgeVoiceScreen), findsOneWidget);

    world.nudgeVoices.failure = null;
    await tester.tap(find.text('Retry'));
    await letVoiceLand(tester);
    expectOn(tester, NudgeVoice.playful);
    expect(world.nudgeVoices.byGroup[world.groupId], NudgeVoice.playful);
    await tester.pumpAndSettle();
    expect(find.text(_failedWords), findsNothing);
  });

  testWidgets('another pick sends the last one\'s toast away, so its Retry '
      'can\'t undo it', (tester) async {
    final world = await open(tester);
    world.nudgeVoices.failure = _failed;
    await tapVoice(tester, NudgeVoice.playful);
    expect(find.text(_failedWords), findsOneWidget);

    world.nudgeVoices.failure = null;
    await tester.tap(voiceRow(NudgeVoice.dry));
    await tester.pumpAndSettle();
    expect(find.text(_failedWords), findsNothing);
    expectOn(tester, NudgeVoice.dry);
    expect(world.nudgeVoices.byGroup[world.groupId], NudgeVoice.dry);
  });

  testWidgets('the last tap wins, however fast they come', (tester) async {
    final world = await open(tester);
    final hold = world.nudgeVoices.hold = Completer<void>();
    await tapVoice(tester, NudgeVoice.playful);
    await tapVoice(tester, NudgeVoice.standard);
    await tapVoice(tester, NudgeVoice.dry);
    // One save at a time.
    expect(world.nudgeVoices.picks, hasLength(1));
    expectOn(tester, NudgeVoice.dry);

    hold.complete();
    await tester.pumpAndSettle();
    expect(
      [for (final pick in world.nudgeVoices.picks) pick.voice],
      [NudgeVoice.playful, NudgeVoice.dry],
    );
    expect(world.nudgeVoices.byGroup[world.groupId], NudgeVoice.dry);
    expectOn(tester, NudgeVoice.dry);
  });

  testWidgets('a save that fails after leaving the page still says so', (
    tester,
  ) async {
    final world = await open(tester);
    final hold = world.nudgeVoices.hold = Completer<void>();
    world.nudgeVoices.failure = _failed;
    await tapVoice(tester, NudgeVoice.playful);
    await tester.tap(topBarText('Group settings'));
    await tester.pumpAndSettle();
    expect(find.byType(NudgeVoiceScreen), findsNothing);

    hold.complete();
    await letVoiceLand(tester);
    expect(find.text(_failedWords), findsOneWidget);
    expect(tester.takeException(), isNull);
    await tester.pumpAndSettle();
  });

  testWidgets('the page leaves by itself when Rounds+ ends', (tester) async {
    final world = await open(tester, voice: NudgeVoice.playful);
    world.groupLimits.change(world.groupId, fakeFreeGroupLimits);
    await tester.pumpAndSettle();
    expect(find.byType(NudgeVoiceScreen), findsNothing);
    expect(find.byType(ManageScreen).hitTestable(), findsOneWidget);
    expect(find.text('Nudge voice'), findsNothing);
  });

  testWidgets('a pick refused because the group has a new owner leaves too', (
    tester,
  ) async {
    final world = await open(tester);
    world.crew.transferElsewhere(world.groupId, jordan.id);
    world.nudgeVoices.failure = const NudgeVoiceFailure(
      NudgeVoiceFailureKind.notYours,
    );
    await tapVoice(tester, NudgeVoice.playful);
    await tester.pumpAndSettle();
    expect(find.byType(NudgeVoiceScreen), findsNothing);
    expect(find.byType(ManageScreen).hitTestable(), findsOneWidget);
    expect(find.text('Nudge voice'), findsNothing);
  });

  testWidgets('a voice that can\'t be read offers another try', (tester) async {
    final world = await open(tester, readFailure: _failed);
    expect(onNudgeVoice(find.text('Couldn’t load the voice')), findsOneWidget);
    expect(samples(), findsNothing);

    world.nudgeVoices.readFailure = null;
    await tester.tap(
      onNudgeVoice(
        find.descendant(
          of: find.byType(ErrorState),
          matching: find.byType(AppButton),
        ),
      ),
    );
    await tester.pumpAndSettle();
    expectOn(tester, NudgeVoice.standard);
    expect(sampleSentences(tester), _standard);
    expect(find.byType(NudgeVoiceSkeleton), findsNothing);
  });

  testWidgets('a screen reader hears each voice and which is on, and a '
      'sample\'s words once', (tester) async {
    final handle = tester.ensureSemantics();
    await open(tester, voice: NudgeVoice.playful);
    expect(find.bySemanticsLabel('Playful, on now. A little silly'), findsOne);
    expect(find.bySemanticsLabel('Dry. Straight to the point'), findsOne);
    expect(find.bySemanticsLabel('Game night. ${_playful.first}'), findsOne);
    expect(
      find.bySemanticsLabel(RegExp(RegExp.escape(_standard.first))),
      findsNothing,
    );
    handle.dispose();
  });
}
