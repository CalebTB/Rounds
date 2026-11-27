import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:rounds/core/theme/theme.dart';
import 'package:rounds/core/widgets/widgets.dart';

import 'harness.dart';

Widget switchFor(bool value, {ValueChanged<bool>? onChanged}) => Align(
  alignment: AlignmentDirectional.centerStart,
  child: AppSwitch(
    value: value,
    onChanged: onChanged,
    semanticLabel: 'Birthday reminders',
  ),
);

void main() {
  testWidgets('off is a fill track with the on-plum knob', (tester) async {
    await pumpComponent(tester, switchFor(false, onChanged: (_) {}));
    expect(paintedIn(colors.fill), findsOneWidget);
    expect(paintedIn(colors.onPlum), findsOneWidget);
  });

  testWidgets('flipping it reports the new value and the track turns plum', (
    tester,
  ) async {
    final values = <bool>[];
    await pumpComponent(tester, switchFor(false, onChanged: values.add));
    await tester.tap(find.byType(AppSwitch));
    expect(values, [true]);

    await pumpComponent(tester, switchFor(true, onChanged: values.add));
    await tester.pump(AppDurations.durationFast);
    expect(paintedIn(colors.plum), findsOneWidget);
  });

  testWidgets('a screen reader hears a switch with its row title and value', (
    tester,
  ) async {
    final handle = tester.ensureSemantics();
    await pumpComponent(tester, switchFor(true, onChanged: (_) {}));
    expect(
      tester.getSemantics(find.byType(AppSwitch)),
      matchesSemantics(
        label: 'Birthday reminders',
        hasToggledState: true,
        isToggled: true,
        hasEnabledState: true,
        isEnabled: true,
        hasTapAction: true,
      ),
    );
    handle.dispose();
  });

  testWidgets('disabled, it shows at half opacity', (tester) async {
    await pumpComponent(tester, switchFor(false));
    expect(tester.widget<Opacity>(find.byType(Opacity)).opacity, lessThan(1));
  });

  testWidgets('its target is tap-min, though the track is smaller', (
    tester,
  ) async {
    await pumpComponent(tester, switchFor(false, onChanged: (_) {}));
    final size = tester.getSize(find.byType(AppSwitch));
    expect(size.height, greaterThanOrEqualTo(AppSizes.tapMin));
    expect(size.width, greaterThanOrEqualTo(AppSizes.switchWidth));
  });

  testWidgets('with Reduce Motion on the two states crossfade', (tester) async {
    await pumpComponent(
      tester,
      switchFor(false, onChanged: (_) {}),
      reduceMotion: true,
    );
    expect(
      find.descendant(
        of: find.byType(AppSwitch),
        matching: find.byType(AnimatedSwitcher),
      ),
      findsOneWidget,
    );
  });
}
