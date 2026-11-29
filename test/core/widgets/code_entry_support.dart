import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:rounds/core/theme/theme.dart';
import 'package:rounds/core/widgets/code_entry/code_box.dart';
import 'package:rounds/core/widgets/code_entry/code_boxes_row.dart';
import 'package:rounds/core/widgets/widgets.dart';

// The words a sign-in screen would hand the code entry, as Motion 4 and
// MvpCodeWrong draw them.
const codeLabel = '6-digit code';
const helper =
    'Nothing yet? Check your spam folder. You can ask for a new one in 0:24.';
const checking = 'Checking the code';
const wrong = 'That code didn’t match. Check the email and try again.';
const accepted = 'That’s the one. Signing you in.';

/// A screen that owns the code's status, as Check your email does: on the
/// sixth digit it starts checking, and the test answers.
class CodeHost extends StatefulWidget {
  const CodeHost({super.key, this.start = CodeEntryStatus.entering});

  final CodeEntryStatus start;

  @override
  State<CodeHost> createState() => CodeHostState();
}

class CodeHostState extends State<CodeHost> {
  late CodeEntryStatus status = widget.start;
  final completed = <String>[];
  final changes = <String>[];

  void answer(CodeEntryStatus next) => setState(() => status = next);

  @override
  Widget build(BuildContext context) => AppCodeEntry(
    label: codeLabel,
    status: status,
    helperText: helper,
    checkingText: checking,
    errorText: wrong,
    acceptedText: accepted,
    onChanged: (code) {
      changes.add(code);
      // Typing again after a wrong code goes back to typing.
      if (status == CodeEntryStatus.wrong) answer(CodeEntryStatus.entering);
    },
    onComplete: (code) {
      completed.add(code);
      answer(CodeEntryStatus.checking);
    },
  );
}

final codeHost = GlobalKey<CodeHostState>();

/// The colours box [i] is drawn in now.
CodeBoxLook boxLook(WidgetTester tester, int i) {
  final box = tester.widget<Container>(
    find
        .descendant(
          of: find.byType(CodeBox).at(i),
          matching: find.byType(Container),
        )
        .first,
  );
  final ground = (box.decoration! as BoxDecoration).color!;
  final ring = ((box.foregroundDecoration! as BoxDecoration).border! as Border)
      .top
      .color;
  final digit = find.descendant(
    of: find.byType(CodeBox).at(i),
    matching: find.byWidgetPredicate(
      (w) => w is Text && w.style?.color != null,
    ),
  );
  final ink = digit.evaluate().isEmpty
      ? AppColors.light.text
      : tester.widget<Text>(digit).style!.color!;
  return CodeBoxLook(ground: ground, ring: ring, ink: ink);
}

/// The digits the boxes show, empty boxes as spaces.
String shownCode(WidgetTester tester) => [
  for (final box in tester.widgetList<CodeBox>(find.byType(CodeBox)))
    box.digit.isEmpty ? ' ' : box.digit,
].join();

/// How far the row of boxes is shaken sideways.
double shakeOf(WidgetTester tester) => tester
    .widget<Transform>(
      find
          .ancestor(
            of: find.byType(CodeBoxesRow),
            matching: find.byType(Transform),
          )
          .first,
    )
    .transform
    .getTranslation()
    .x;

/// Types [code] one key at a time, as on the phone's keyboard.
Future<void> typeCode(WidgetTester tester, String code) async {
  final field = find.byType(TextField);
  var typed = tester.widget<TextField>(field).controller!.text;
  for (final key in code.split('')) {
    typed += key;
    await tester.enterText(field, typed);
    await tester.pump();
    typed = tester.widget<TextField>(field).controller!.text;
  }
}
