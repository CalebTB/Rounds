// AppFieldGroup: fields with one line under them all. It shakes as one
// entry when an error appears and on each failed try (Motion 15), but not
// when its line moves on to another problem as one is fixed.
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:rounds/core/theme/theme.dart';
import 'package:rounds/core/widgets/widgets.dart';

import 'harness.dart';

/// A group whose line the test sets.
class _Group extends StatefulWidget {
  const _Group({super.key});

  @override
  State<_Group> createState() => _GroupState();
}

class _GroupState extends State<_Group> {
  String? error;
  int fails = 0;

  void show(String? next) => setState(() => error = next);

  void failed(String next) => setState(() {
    error = next;
    fails++;
  });

  @override
  Widget build(BuildContext context) => AppFieldGroup(
    errorText: error,
    errorCount: fails,
    helperText: helper,
    fields: const Row(
      children: [
        Expanded(child: AppTextField(label: 'Day')),
        Expanded(child: AppTextField(label: 'Year')),
      ],
    ),
  );
}

final group = GlobalKey<_GroupState>();

const helper = 'The year is optional.';
const month = 'Pick the month of your birthday.';
const day = 'Add the day of your birthday.';

/// How far the group is shaken sideways: the most of any shake around the
/// Day field.
double shakeOf(WidgetTester tester) => tester
    .widgetList<Transform>(
      find.ancestor(
        of: find.byType(EditableText).first,
        matching: find.byType(Transform),
      ),
    )
    .fold(0, (most, move) {
      final x = move.transform.getTranslation().x.abs();
      return x > most ? x : most;
    });

/// The most the group moves over the shake's length.
Future<double> mostShake(WidgetTester tester) async {
  var most = 0.0;
  for (var i = 0; i < 10; i++) {
    await tester.pump(AppDurations.durationBase ~/ 10);
    final now = shakeOf(tester);
    if (now > most) most = now;
  }
  return most;
}

void main() {
  testWidgets('shows the helper, then the error in its place', (tester) async {
    await pumpComponent(tester, _Group(key: group));
    expect(find.text(helper), findsOneWidget);
    group.currentState!.failed(month);
    await tester.pumpAndSettle();
    expect(find.text(month), findsOneWidget);
    expect(find.text(helper), findsNothing);
  });

  testWidgets('an error appearing shakes the fields as one', (tester) async {
    await pumpComponent(tester, _Group(key: group));
    group.currentState!.show(month);
    await tester.pump();
    expect(await mostShake(tester), greaterThan(0));
    await tester.pumpAndSettle();
    expect(shakeOf(tester), 0);
  });

  testWidgets('the line moving on to another problem doesn\'t shake; a '
      'failed try does, even with the same line', (tester) async {
    await pumpComponent(tester, _Group(key: group));
    group.currentState!.failed(month);
    await tester.pumpAndSettle();

    group.currentState!.show(day);
    await tester.pump();
    expect(await mostShake(tester), 0);
    await tester.pumpAndSettle();
    expect(find.text(day), findsOneWidget);

    group.currentState!.failed(day);
    await tester.pump();
    expect(await mostShake(tester), greaterThan(0));
  });

  testWidgets('with Reduce Motion on nothing shakes', (tester) async {
    await pumpComponent(tester, _Group(key: group), reduceMotion: true);
    group.currentState!.failed(month);
    await tester.pump();
    expect(await mostShake(tester), 0);
  });
}
