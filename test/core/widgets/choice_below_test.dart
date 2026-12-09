// AppChoice's below (MvpSantaEventAsk): what it is given sits under the
// options inside the same track, its edge and corners around both, and it
// is outside the radio group a screen reader hears.
import 'package:flutter/semantics.dart' show SemanticsRole;
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:rounds/core/widgets/widgets.dart';

import 'choice_support.dart';
import 'harness.dart';

Widget _choice({Widget? below}) => AppChoice<Answer>(
  semanticLabel: 'Your RSVP',
  options: rsvpOptions,
  picked: Answer.going,
  onPicked: (_) {},
  below: below,
);

/// The track's box: its edge and corners.
Finder get _box => find
    .descendant(
      of: find.byType(AppChoice<Answer>),
      matching: find.byType(DecoratedBox),
    )
    .first;

/// The radio group around the options.
Finder get _group => find.byWidgetPredicate(
  (widget) =>
      widget is Semantics && widget.properties.role == SemanticsRole.radioGroup,
);

void main() {
  testWidgets('below sits under the options, inside the track\'s box', (
    tester,
  ) async {
    await pumpComponent(tester, _choice(below: const Text('Underneath')));
    final box = tester.getRect(_box);
    final under = tester.getRect(find.text('Underneath'));
    final going = tester.getRect(find.text('Going'));
    expect(under.top, greaterThan(going.bottom));
    expect(box.expandToInclude(under), box);
    expect(box.top, lessThan(going.top));
  });

  testWidgets('the radio group holds the options only, not what is below', (
    tester,
  ) async {
    await pumpComponent(tester, _choice(below: const Text('Underneath')));
    expect(
      find.descendant(of: _group, matching: find.text('Going')),
      findsOneWidget,
    );
    expect(
      find.descendant(of: _group, matching: find.text('Underneath')),
      findsNothing,
    );
    expect(
      find.descendant(of: _box, matching: find.text('Underneath')),
      findsOneWidget,
    );
  });

  testWidgets('without below the group is around the whole box, as before', (
    tester,
  ) async {
    await pumpComponent(tester, _choice());
    expect(find.descendant(of: _group, matching: _box), findsOneWidget);
  });
}
