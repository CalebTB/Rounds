import 'package:flutter/services.dart';
import 'package:flutter_svg/flutter_svg.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:rounds/core/theme/theme.dart';
import 'package:rounds/core/widgets/widgets.dart';

import 'harness.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  test('every icon name has its file, tintable with currentColor', () async {
    for (final icon in AppIcons.values) {
      final svg = await rootBundle.loadString(icon.assetPath);
      expect(svg, contains('currentColor'), reason: icon.name);
      expect(svg.contains('id="ground"'), icon.hasGround, reason: icon.name);
    }
  });

  testWidgets('an icon is iconMd by default and tinted from the theme', (
    tester,
  ) async {
    await pumpComponent(
      tester,
      Align(
        alignment: AlignmentDirectional.centerStart,
        child: AppIcon(AppIcons.bell, color: colors.textSubtle),
      ),
    );
    expect(tester.getSize(find.byType(AppIcon)).width, AppSizes.iconMd);
    final picture = tester.widget<SvgPicture>(find.byType(SvgPicture));
    expect(
      picture.colorFilter,
      ColorFilter.mode(colors.textSubtle, BlendMode.srcIn),
    );
  });

  testWidgets('an icon with a see-through part keeps it the ground colour', (
    tester,
  ) async {
    await pumpComponent(
      tester,
      const Align(
        alignment: AlignmentDirectional.centerStart,
        child: AppIcon(AppIcons.tabEventsCurrent),
      ),
    );
    final picture = tester.widget<SvgPicture>(find.byType(SvgPicture));
    expect(picture.colorFilter, isNull);
  });

  testWidgets('an icon is decoration unless it has a label', (tester) async {
    await pumpComponent(
      tester,
      const Column(
        children: [
          AppIcon(AppIcons.alert),
          AppIcon(AppIcons.offline, semanticLabel: 'Offline'),
        ],
      ),
    );
    expect(find.bySemanticsLabel('Offline'), findsOneWidget);
  });
}
