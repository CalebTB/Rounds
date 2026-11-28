import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:rounds/core/theme/theme.dart';
import 'package:rounds/core/widgets/text_field/field_feedback.dart';
import 'package:rounds/core/widgets/text_field/field_note.dart';
import 'package:rounds/core/widgets/widgets.dart';

import 'harness.dart';

/// A field whose error the test sets.
class _Form extends StatefulWidget {
  const _Form({super.key});

  @override
  State<_Form> createState() => _FormState();
}

class _FormState extends State<_Form> {
  String? error;
  int fails = 0;

  void show(String? next) => setState(() => error = next);

  /// What a screen does when a try fails: show the error, and count it.
  void failed(String next) => setState(() {
    error = next;
    fails++;
  });

  @override
  Widget build(BuildContext context) =>
      AppTextField(label: 'Invite code', errorText: error, errorCount: fails);
}

final form = GlobalKey<_FormState>();

/// How far the field's box is shaken sideways.
double shakeOf(WidgetTester tester) => tester
    .widget<Transform>(
      find
          .descendant(
            of: find.byType(FieldFeedback),
            matching: find.byType(Transform),
          )
          .first,
    )
    .transform
    .getTranslation()
    .x;

/// The error line's opacity and how far above its place it is.
({double opacity, double above}) noteOf(WidgetTester tester, String text) {
  final note = find.ancestor(
    of: find.text(text),
    matching: find.byType(FieldNote),
  );
  final fade = tester.widget<FadeTransition>(
    find.ancestor(of: note, matching: find.byType(FadeTransition)).first,
  );
  final moves = find.ancestor(of: note, matching: find.byType(Transform));
  final above = moves.evaluate().isEmpty
      ? 0.0
      : -tester.widget<Transform>(moves.first).transform.getTranslation().y;
  return (opacity: fade.opacity.value, above: above);
}

const wrong = 'That code didn’t work. Check it with whoever sent it.';
const expired = 'That code has expired. Ask for a new one.';

void main() {
  testWidgets('input formatters shape what is typed', (tester) async {
    final controller = TextEditingController();
    addTearDown(controller.dispose);
    await pumpComponent(
      tester,
      AppTextField(
        label: 'Day',
        controller: controller,
        inputFormatters: [FilteringTextInputFormatter.digitsOnly],
      ),
    );
    await tester.enterText(find.byType(TextField), 'a1b2');
    expect(controller.text, '12');
  });

  testWidgets('a maximum length counts as the server does, keeps whole '
      'characters, and shows no counter', (tester) async {
    final controller = TextEditingController();
    addTearDown(controller.dispose);
    await pumpComponent(
      tester,
      AppTextField(label: 'First name', controller: controller, maxLength: 4),
    );
    // A family emoji is one character on screen and five code points.
    await tester.enterText(find.byType(TextField), 'Al👨‍👩‍👧');
    expect(controller.text, 'Al');

    await tester.enterText(find.byType(TextField), 'Alexander');
    expect(controller.text, 'Alex');
    expect(tester.widget<TextField>(find.byType(TextField)).maxLength, isNull);
    expect(find.textContaining('/4'), findsNothing);
  });

  testWidgets('an error shakes the field once and drops in (Motion 15)', (
    tester,
  ) async {
    await pumpComponent(tester, _Form(key: form));
    expect(shakeOf(tester), 0);

    form.currentState!.show(wrong);
    await tester.pump();
    await tester.pump(AppDurations.durationBase ~/ 5);
    expect(shakeOf(tester), closeTo(MotionAmounts.fieldShake.first, 0.01));
    final arriving = noteOf(tester, wrong);
    expect(arriving.opacity, inExclusiveRange(0, 1));
    expect(arriving.above, inExclusiveRange(0, MotionAmounts.fieldErrorDrop));

    await tester.pumpAndSettle();
    expect(shakeOf(tester), 0);
    final landed = noteOf(tester, wrong);
    expect(landed.opacity, 1);
    expect(landed.above, 0);
    expect(inkOf(tester, wrong), colors.danger);
  });

  testWidgets('a different error shakes it again; the same one does not', (
    tester,
  ) async {
    await pumpComponent(tester, _Form(key: form));
    form.currentState!.show(wrong);
    await tester.pumpAndSettle();

    form.currentState!.show(wrong);
    await tester.pump();
    await tester.pump(AppDurations.durationBase ~/ 5);
    expect(shakeOf(tester), 0);

    form.currentState!.show(expired);
    await tester.pump();
    await tester.pump(AppDurations.durationBase ~/ 5);
    expect(shakeOf(tester), isNot(0));
    await tester.pumpAndSettle();
    expect(find.text(expired), findsOneWidget);
    expect(find.text(wrong), findsNothing);
  });

  testWidgets('a second failed try shakes it again, with the same error', (
    tester,
  ) async {
    await pumpComponent(tester, _Form(key: form));
    form.currentState!.failed(wrong);
    await tester.pumpAndSettle();
    expect(shakeOf(tester), 0);

    form.currentState!.failed(wrong);
    await tester.pump();
    await tester.pump(AppDurations.durationBase ~/ 5);
    expect(shakeOf(tester), closeTo(MotionAmounts.fieldShake.first, 0.01));
    await tester.pumpAndSettle();
    expect(shakeOf(tester), 0);
    expect(find.text(wrong), findsOneWidget);
  });

  testWidgets('with Reduce Motion on a second failed try doesn\'t shake '
      'either', (tester) async {
    await pumpComponent(tester, _Form(key: form), reduceMotion: true);
    form.currentState!.failed(wrong);
    await tester.pumpAndSettle();
    form.currentState!.failed(wrong);
    await tester.pump();
    await tester.pump(AppDurations.durationBase ~/ 5);
    expect(shakeOf(tester), 0);
  });

  testWidgets('with Reduce Motion on nothing shakes and the error only '
      'crossfades', (tester) async {
    await pumpComponent(tester, _Form(key: form), reduceMotion: true);
    form.currentState!.show(wrong);
    await tester.pump();
    for (var i = 1; i <= 4; i++) {
      await tester.pump(AppDurations.durationBase ~/ 10);
      expect(shakeOf(tester), 0);
    }
    await tester.pumpAndSettle();
    form.currentState!.show(null);
    await tester.pumpAndSettle();
    form.currentState!.show(expired);
    await tester.pump();
    await tester.pump(AppDurations.durationFast ~/ 2);
    final arriving = noteOf(tester, expired);
    expect(arriving.opacity, inExclusiveRange(0, 1));
    expect(arriving.above, 0);
    expect(shakeOf(tester), 0);
  });

  testWidgets('the error clears when the screen takes it away', (tester) async {
    await pumpComponent(tester, _Form(key: form));
    form.currentState!.show(wrong);
    await tester.pumpAndSettle();
    form.currentState!.show(null);
    await tester.pumpAndSettle();
    expect(find.text(wrong), findsNothing);
  });
}
