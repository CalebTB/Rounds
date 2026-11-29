import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:rounds/core/widgets/choice/choice_segment.dart';
import 'package:rounds/core/widgets/choice/choice_track.dart';
import 'package:rounds/core/widgets/widgets.dart';

/// The RSVP's three answers, as a screen would hand them to the choice.
enum Answer { going, maybe, cantGo }

const rsvpOptions = [
  AppChoiceOption(value: Answer.going, label: 'Going'),
  AppChoiceOption(value: Answer.maybe, label: 'Maybe'),
  AppChoiceOption(value: Answer.cantGo, label: 'Can’t go'),
];

/// A screen that owns the answer, as the caller does: it shows a pick the
/// moment it is made, and can put the old one back, as after a failed
/// save.
class AnswerHost extends StatefulWidget {
  const AnswerHost({super.key, this.start});

  final Answer? start;

  @override
  State<AnswerHost> createState() => AnswerHostState();
}

class AnswerHostState extends State<AnswerHost> {
  late Answer? answer = widget.start;

  /// Every answer the choice reported, in order.
  final picks = <Answer>[];

  /// Puts [old] back, as the screen does when a save fails.
  void putBack(Answer? old) => setState(() => answer = old);

  @override
  Widget build(BuildContext context) {
    return AppChoice<Answer>(
      options: rsvpOptions,
      picked: answer,
      semanticLabel: 'Your RSVP',
      onPicked: (value) {
        picks.add(value);
        setState(() => answer = value);
      },
    );
  }
}

/// The track as last built: where its plum is and how it shows.
ChoiceTrack trackOf(WidgetTester tester) =>
    tester.widget<ChoiceTrack>(find.byType(ChoiceTrack));

RenderChoiceTrack trackRender(WidgetTester tester) =>
    tester.renderObject<RenderChoiceTrack>(find.byType(ChoiceTrack));

/// The segment that holds [label].
Finder segmentOf(String label) =>
    find.ancestor(of: find.text(label), matching: find.byType(ChoiceSegment));

/// The haptics that reached the phone.
List<Object?> recordHaptics(WidgetTester tester) {
  final haptics = <Object?>[];
  tester.binding.defaultBinaryMessenger.setMockMethodCallHandler(
    SystemChannels.platform,
    (call) async {
      if (call.method == 'HapticFeedback.vibrate') haptics.add(call.arguments);
      return null;
    },
  );
  addTearDown(
    () => tester.binding.defaultBinaryMessenger.setMockMethodCallHandler(
      SystemChannels.platform,
      null,
    ),
  );
  return haptics;
}
