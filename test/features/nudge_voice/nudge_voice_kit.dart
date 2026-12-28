// What the nudge voice tests share: the way into the page as the owner of a
// group with Rounds+, and what its rows and samples show.
import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';
import 'package:rounds/core/navigation/app_routes.dart';
import 'package:rounds/core/theme/theme.dart';
import 'package:rounds/core/widgets/widgets.dart';
import 'package:rounds/features/app_icon/app_icon_mark.dart';
import 'package:rounds/features/nudge_voice/changing_sentence.dart';
import 'package:rounds/features/nudge_voice/nudge_voice.dart';
import 'package:rounds/features/nudge_voice/nudge_voice_choice_row.dart';
import 'package:rounds/features/nudge_voice/nudge_voice_sample.dart';
import 'package:rounds/features/nudge_voice/nudge_voice_screen.dart';

/// Opens Nudge voice over the Crew tab's Group settings.
Future<void> openNudgeVoice(WidgetTester tester) async {
  final router = GoRouter.of(tester.element(find.byType(AppTabBar)))
    ..go(AppRoutes.crewManage);
  await tester.pumpAndSettle();
  router.push(AppRoutes.nudgeVoiceOver(AppRoutes.crewManage));
  await tester.pumpAndSettle();
}

/// [finder] on the page only, not on Group settings under it.
Finder onNudgeVoice(Finder finder) =>
    find.descendant(of: find.byType(NudgeVoiceScreen), matching: finder);

/// [voice]'s row on the page.
Finder voiceRow(NudgeVoice voice) => onNudgeVoice(
  find.byWidgetPredicate(
    (widget) => widget is NudgeVoiceChoiceRow && widget.voice == voice,
  ),
);

/// How solid [voice]'s check is: the second of the mark's two layers.
double checkOf(WidgetTester tester, NudgeVoice voice) => tester
    .widgetList<Opacity>(
      find.descendant(
        of: find.descendant(
          of: voiceRow(voice),
          matching: find.byType(AppIconMark),
        ),
        matching: find.byType(Opacity),
      ),
    )
    .last
    .opacity;

/// The three samples, top to bottom.
Finder samples() => onNudgeVoice(find.byType(NudgeVoiceSample));

/// How solid each voice's words are in the sample at [index].
Map<NudgeVoice, double> wordsIn(WidgetTester tester, int index) {
  final sentence = find.descendant(
    of: samples().at(index),
    matching: find.byType(ChangingSentence),
  );
  final voices = tester.widget<ChangingSentence>(sentence).sentences.keys;
  final layers = tester.widgetList<Opacity>(
    find.descendant(of: sentence, matching: find.byType(Opacity)),
  );
  return Map.fromIterables(voices, [for (final it in layers) it.opacity]);
}

/// The sentences seen in the samples, top to bottom, once nothing moves.
List<String> sampleSentences(WidgetTester tester) => [
  for (var i = 0; i < samples().evaluate().length; i++)
    tester.widget<NudgeVoiceSample>(samples().at(i)).sentences[wordsIn(
      tester,
      i,
    ).entries.singleWhere((it) => it.value == 1).key]!,
];

/// Taps [voice]'s row and lets Motion 69 finish, but not a toast's stay.
Future<void> tapVoice(WidgetTester tester, NudgeVoice voice) async {
  await tester.ensureVisible(voiceRow(voice));
  await tester.pumpAndSettle();
  await tester.tap(voiceRow(voice));
  await letVoiceLand(tester);
}

/// Past Motion 69's last fade, and past a toast's way in.
Future<void> letVoiceLand(WidgetTester tester) async {
  await tester.pump();
  for (var i = 0; i < 3; i++) {
    await tester.pump(AppDurations.durationBase);
  }
}
