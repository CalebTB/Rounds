import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:rounds/core/widgets/widgets.dart';
import 'package:rounds/features/santa/widgets/drawing_names.dart';
import 'package:rounds/features/santa/widgets/match_card.dart';
import 'package:rounds/features/santa/widgets/match_card_controller.dart';
import 'package:rounds/features/santa/widgets/revealed_match.dart';

/// Everyone who is in, as on Motion 24's board.
const List<AvatarPerson> everyoneIn = [
  (name: 'Caleb', color: AvatarColor.plum, photo: null, id: null),
  (name: 'Dana', color: AvatarColor.lavender, photo: null, id: null),
  (name: 'Jordan', color: AvatarColor.plum, photo: null, id: null),
  (name: 'Marcus', color: AvatarColor.coral, photo: null, id: null),
  (name: 'Priya', color: AvatarColor.sunny, photo: null, id: null),
  (name: 'Sam', color: AvatarColor.mint, photo: null, id: null),
  (name: 'Tess', color: AvatarColor.sunny, photo: null, id: null),
];

/// Your match, as on MvpSantaRevealed.
const AvatarPerson sam = (
  name: 'Sam',
  color: AvatarColor.mint,
  photo: null,
  id: null,
);

/// Your match card, revealing [match], still unless it [wiggles].
MatchCard matchCard({
  MatchCardController? controller,
  AvatarPerson match = sam,
  bool arrives = false,
  bool wiggles = false,
}) => MatchCard(
  controller: controller,
  arrives: arrives,
  wiggles: wiggles,
  revealed: (context, landing) =>
      RevealedMatch(person: match, landing: landing),
);

/// A screen running a draw, as host setup does: the server's answer is
/// passed in when it comes, and every settle is kept.
class DrawHost extends StatefulWidget {
  const DrawHost({super.key, this.people = everyoneIn});

  final List<AvatarPerson> people;

  @override
  State<DrawHost> createState() => DrawHostState();
}

class DrawHostState extends State<DrawHost> {
  DrawOutcome? outcome;
  final settled = <DrawOutcome>[];

  void answer(DrawOutcome value) => setState(() => outcome = value);

  @override
  Widget build(BuildContext context) => DrawingNames(
    people: widget.people,
    outcome: outcome,
    onSettled: settled.add,
  );
}

/// Every haptic the app asks for during the test, by its kind.
List<String?> recordHaptics(WidgetTester tester) {
  final haptics = <String?>[];
  final messenger = tester.binding.defaultBinaryMessenger;
  messenger.setMockMethodCallHandler(SystemChannels.platform, (call) async {
    if (call.method == 'HapticFeedback.vibrate') {
      haptics.add(call.arguments as String?);
    }
    return null;
  });
  addTearDown(
    () => messenger.setMockMethodCallHandler(SystemChannels.platform, null),
  );
  return haptics;
}

/// Turns on the phone's own Reduce Motion, as iPhone's and Android's
/// settings do, so a test sees whether a motion keeps its length.
void phoneReducesMotion(WidgetTester tester) {
  tester.platformDispatcher.accessibilityFeaturesTestValue =
      const FakeAccessibilityFeatures(disableAnimations: true);
  addTearDown(tester.platformDispatcher.clearAccessibilityFeaturesTestValue);
}

/// Runs [length] in frames about 16 ms apart, as a phone draws them, so a
/// part that starts partway, at a point the motion reaches, starts on
/// time.
Future<void> frames(WidgetTester tester, Duration length) async {
  const frame = Duration(milliseconds: 16);
  for (var left = length; left > Duration.zero; left -= frame) {
    await tester.pump(left < frame ? left : frame);
  }
}

/// Steps just past the end of a part: a run is done once time is past its
/// length, and the next part's clock starts on the frame after.
Future<void> stepPast(WidgetTester tester) async {
  await tester.pump(const Duration(milliseconds: 1));
  await tester.pump();
}
