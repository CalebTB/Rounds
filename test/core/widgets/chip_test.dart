import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:rounds/core/theme/theme.dart';
import 'package:rounds/core/widgets/widgets.dart';

import 'harness.dart';

void main() {
  testWidgets('each status has its tint and ink', (tester) async {
    await pumpComponent(
      tester,
      const Wrap(
        children: [
          AppChip(label: 'Going', tone: AppChipTone.positive, showCheck: true),
          AppChip(label: 'Maybe', tone: AppChipTone.pending),
          AppChip(label: 'Reply', tone: AppChipTone.needsYou),
          AppChip(label: 'Can’t go'),
        ],
      ),
    );
    expect(paintedIn(colors.mintTint), findsOneWidget);
    expect(inkOf(tester, 'Going'), colors.mintInk);
    expect(paintedIn(colors.sunnyTint), findsOneWidget);
    expect(inkOf(tester, 'Maybe'), colors.sunnyInk);
    expect(paintedIn(colors.coralTint), findsOneWidget);
    expect(inkOf(tester, 'Reply'), colors.coralInk);
    expect(paintedIn(colors.fill), findsOneWidget);
    expect(inkOf(tester, 'Can’t go'), colors.textMuted);
    // Your own Going differs by shape too.
    expect(find.byType(AppIcon), findsOneWidget);
  });

  testWidgets('standard and compact chips keep their minimum heights', (
    tester,
  ) async {
    await pumpComponent(
      tester,
      const Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          AppChip(label: 'Going', tone: AppChipTone.positive),
          AppChip(label: 'Maybe', tone: AppChipTone.pending, compact: true),
        ],
      ),
    );
    final chips = find.byType(AppChip);
    expect(
      tester.getSize(chips.first).height,
      greaterThanOrEqualTo(AppSizes.chipMd),
    );
    expect(
      tester.getSize(chips.last).height,
      greaterThanOrEqualTo(AppSizes.chipSm),
    );
  });

  testWidgets('a tag is micro and uppercase', (tester) async {
    await pumpComponent(
      tester,
      const AppChip.tag(label: 'Birthday', tone: AppChipTone.pending),
    );
    final tag = tester.widget<Text>(find.text('BIRTHDAY'));
    expect(tag.style!.fontSize, AppTextStyles.micro.fontSize);
  });

  testWidgets('the Reply chip can be tapped, with a tap-min target', (
    tester,
  ) async {
    var opened = 0;
    await pumpComponent(
      tester,
      Align(
        alignment: AlignmentDirectional.centerStart,
        child: AppChip(
          label: 'Reply',
          tone: AppChipTone.needsYou,
          compact: true,
          onTap: () => opened++,
        ),
      ),
    );
    expect(
      tester.getSize(find.byType(AppChip)).height,
      greaterThanOrEqualTo(AppSizes.tapMin),
    );
    await tester.tap(find.text('Reply'));
    expect(opened, 1);
  });
}
