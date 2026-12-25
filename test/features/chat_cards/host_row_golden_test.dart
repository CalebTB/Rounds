// Chat piece 6, Part B: the host's row as V2ChatCardWaiting and its dark
// twin draw it, before nudging and nudged today, on the event card's
// ground, as iPhone draws it. The full board's screen gets its board shot
// once piece 5's card is joined (the Chat 6 join); until then these
// guard how the row looks. Made and checked on Linux only, like the board
// shots:
//   flutter test --update-goldens test/features/chat_cards/host_row_golden_test.dart
@TestOn('linux')
library;

import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:rounds/features/chat_suggest/card_waiting.dart';

import '../../support/real_font.dart';
import 'host_row_kit.dart';

void main() {
  setUpAll(() async {
    await loadRoboto();
    await loadRobotoAsIphoneFont();
  });

  final states = {
    'before': waitingThree,
    'nudged': CardWaiting(
      people: waitingThree.people,
      nudgeAllBackAt: saturdayNoon.add(const Duration(hours: 20)),
    ),
  };
  for (final MapEntry(key: state, value: waiting) in states.entries) {
    for (final (theme, brightness) in [
      ('light', Brightness.light),
      ('dark', Brightness.dark),
    ]) {
      for (final (size, textScale) in [('', 1.0), ('-largest', 2.0)]) {
        final name = 'host_row_$state$size';
        testWidgets('$name ($theme) looks as its golden', (tester) async {
          final kit = HostRowKit(waiting: waiting);
          await kit.pump(
            tester,
            brightness: brightness,
            width: textScale == 1 ? 390 : 320,
            textScale: textScale,
          );
          await expectLater(
            find.byType(ListView),
            matchesGoldenFile('goldens/$theme/$name.png'),
          );
        }, variant: TargetPlatformVariant.only(TargetPlatform.iOS));
      }
    }
  }
}
