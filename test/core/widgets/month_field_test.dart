import 'package:cupertino_ui/cupertino_ui.dart' show CupertinoPicker;
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:rounds/core/theme/theme.dart';
import 'package:rounds/core/widgets/text_field/field_label.dart';
import 'package:rounds/core/widgets/widgets.dart';

import 'harness.dart';

/// A month field that keeps what was picked, and every change.
class _Birthday extends StatefulWidget {
  const _Birthday({this.month, this.error});

  final int? month;
  final String? error;

  @override
  State<_Birthday> createState() => _BirthdayState();
}

final changes = <int>[];

class _BirthdayState extends State<_Birthday> {
  late int? month = widget.month;

  @override
  Widget build(BuildContext context) => AppMonthField(
    label: 'Month',
    month: month,
    errorText: widget.error,
    onChanged: (next) {
      changes.add(next);
      setState(() => month = next);
    },
  );
}

bool floated(WidgetTester tester) =>
    tester.widgetList<FieldLabelFace>(find.byType(FieldLabelFace)).first.shown;

/// The colour the field's ring is on its way to, as it changes in
/// `durationFast`: the inner of the box's two colour tweens (the outer is
/// its ground).
Color ringOf(WidgetTester tester) => tester
    .widgetList<KeptTween<Color?>>(
      find.byWidgetPredicate((widget) => widget is KeptTween<Color?>),
    )
    .last
    .tween
    .end!;

void main() {
  setUp(changes.clear);

  testWidgets('looks like a text field: the label rests with no month', (
    tester,
  ) async {
    await pumpComponent(tester, const _Birthday());
    expect(floated(tester), isFalse);
    expect(ringOf(tester), colors.fill);
    expect(
      tester.getSize(fieldBoxFinder).height,
      greaterThanOrEqualTo(AppSizes.fieldMin),
    );
  });

  testWidgets('shows the month by name, the label floated above it', (
    tester,
  ) async {
    final semantics = tester.ensureSemantics();
    await pumpComponent(tester, const _Birthday(month: 3));
    expect(find.text('March'), findsOneWidget);
    expect(floated(tester), isTrue);
    final words = tester.widget<Text>(find.text('March'));
    expect(words.style!.fontSize, AppTextStyles.bodyStrong.fontSize);
    expect(
      tester.getSemantics(find.byType(AppPickerField)),
      matchesSemantics(
        label: 'Month',
        value: 'March',
        isButton: true,
        hasEnabledState: true,
        isEnabled: true,
        hasTapAction: true,
      ),
    );
    semantics.dispose();
  });

  testWidgets('an error shows under it, as a text field does', (tester) async {
    await pumpComponent(
      tester,
      const _Birthday(error: 'Pick the month of your birthday.'),
    );
    expect(ringOf(tester), colors.danger);
    expect(inkOf(tester, 'Pick the month of your birthday.'), colors.danger);
  });

  group('on Android', () {
    testWidgets('opens the Material menu of the twelve months, and a pick '
        'sets it', (tester) async {
      await pumpComponent(
        tester,
        const _Birthday(),
        platform: TargetPlatform.android,
      );
      await tester.tap(find.byType(AppMonthField));
      await tester.pumpAndSettle();
      expect(find.byType(PopupMenuItem<int>), findsNWidgets(12));
      expect(find.byType(CupertinoPicker), findsNothing);
      expect(ringOf(tester), colors.plum);

      await tester.tap(find.text('March').last);
      await tester.pumpAndSettle();
      expect(changes, [3]);
      expect(find.byType(PopupMenuItem<int>), findsNothing);
      expect(find.text('March'), findsOneWidget);
      expect(ringOf(tester), colors.fill);
    });

    testWidgets('closing the menu without a pick changes nothing', (
      tester,
    ) async {
      await pumpComponent(
        tester,
        const _Birthday(month: 7),
        platform: TargetPlatform.android,
      );
      await tester.tap(find.byType(AppMonthField));
      await tester.pumpAndSettle();
      await tester.tapAt(const Offset(2, 2));
      await tester.pumpAndSettle();
      expect(changes, isEmpty);
      expect(find.text('July'), findsOneWidget);
    });
  });

  for (final width in [smallPhone, largePhone]) {
    testWidgets('holds at $width wide and the largest text', (tester) async {
      await pumpComponent(
        tester,
        const _Birthday(month: 9, error: 'Pick the month of your birthday.'),
        width: width,
        textScale: largestText,
      );
      expect(tester.takeException(), isNull);
    });
  }
}

/// The field's box: the one with the ring drawn over it.
final Finder fieldBoxFinder = find.byWidgetPredicate(
  (widget) => widget is Container && widget.foregroundDecoration != null,
);
