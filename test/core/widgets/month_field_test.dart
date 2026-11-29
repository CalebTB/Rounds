import 'package:cupertino_ui/cupertino_ui.dart' show CupertinoPicker;
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:rounds/core/theme/theme.dart';
import 'package:rounds/core/widgets/text_field/field_label.dart';
import 'package:rounds/core/widgets/widgets.dart';

import '../../support/app_harness.dart'
    show largestPhone, smallestPhone, strings;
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

  group('on iPhone', () {
    testWidgets('opens the wheel from the bottom, turns the month as it '
        'turns, and Done closes it', (tester) async {
      await pumpComponent(tester, const _Birthday(month: 3));
      await tester.tap(find.byType(AppMonthField));
      await tester.pumpAndSettle();
      expect(find.byType(CupertinoPicker), findsOneWidget);
      expect(ringOf(tester), colors.plum);

      final picker = tester.widget<CupertinoPicker>(
        find.byType(CupertinoPicker),
      );
      await tester.drag(
        find.byType(CupertinoPicker),
        Offset(0, -picker.itemExtent * 2),
      );
      await tester.pumpAndSettle();
      expect(changes.last, 5);

      await tester.tap(find.text(strings.monthPickerDone));
      await tester.pumpAndSettle();
      expect(find.byType(CupertinoPicker), findsNothing);
      expect(find.text('May'), findsOneWidget);
      expect(ringOf(tester), colors.fill);
    });

    testWidgets('Done is drawn plainly, with no underline: the popup gives '
        'its words a Material to sit in', (tester) async {
      await pumpComponent(tester, const _Birthday(month: 3));
      await tester.tap(find.byType(AppMonthField));
      await tester.pumpAndSettle();
      // The style the words are drawn in, what the Text inherits included.
      final drawn = tester
          .widget<RichText>(
            find.descendant(
              of: find.text(strings.monthPickerDone),
              matching: find.byType(RichText),
            ),
          )
          .text
          .style;
      expect(drawn?.decoration ?? TextDecoration.none, TextDecoration.none);
      expect(drawn?.color, colors.text);
    });

    testWidgets('Done with no month yet keeps the one showing, January', (
      tester,
    ) async {
      await pumpComponent(tester, const _Birthday());
      await tester.tap(find.byType(AppMonthField));
      await tester.pumpAndSettle();
      await tester.tap(find.text(strings.monthPickerDone));
      await tester.pumpAndSettle();
      expect(changes, [1]);
      expect(find.text('January'), findsOneWidget);
    });

    // iPhone's largest accessibility text sizes reach about three times the
    // default, past the components' usual largest: there the wheel can't
    // show all its rows on a small phone.
    const accessibilityText = 3.0;
    for (final phone in [smallestPhone, largestPhone]) {
      for (final scale in [largestText, accessibilityText]) {
        testWidgets('the wheel holds on the ${phone.name} at ${scale}x text', (
          tester,
        ) async {
          await pumpComponent(
            tester,
            const _Birthday(month: 9),
            width: phone.size.width,
            height: phone.size.height,
            safeArea: phone.safeArea,
            textScale: scale,
          );
          await tester.tap(find.byType(AppMonthField));
          await tester.pumpAndSettle();
          expect(tester.takeException(), isNull);
          final done = find.text(strings.monthPickerDone);
          expect(done.hitTestable(), findsOneWidget);
          expect(
            tester.getTopLeft(done).dy,
            greaterThanOrEqualTo(phone.safeArea.top),
            reason: 'Done stays clear of the status bar',
          );
          final wheel = tester.getRect(find.byType(CupertinoPicker));
          expect(wheel.bottom, lessThanOrEqualTo(phone.size.height));
          final row = tester
              .widget<CupertinoPicker>(find.byType(CupertinoPicker))
              .itemExtent;
          expect(
            wheel.height,
            greaterThanOrEqualTo(row),
            reason: 'a row shows',
          );
          expect(find.text('September').hitTestable(), findsWidgets);
        });
      }
    }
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
