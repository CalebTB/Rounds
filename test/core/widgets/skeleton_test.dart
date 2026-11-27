import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:rounds/core/theme/theme.dart';
import 'package:rounds/core/widgets/widgets.dart';

import 'harness.dart';

bool shown(WidgetTester tester) =>
    tester.widget<Visibility>(find.byType(Visibility)).visible;

/// A real row of the shape a skeleton row stands in for: one title line
/// and one second line, short enough to stay on one line at every size.
const realRow = AppListRow(
  title: 'Jordan',
  subtitle: 'Admin',
  leading: AppAvatar(name: 'Jordan', color: AvatarColor.plum),
);

void main() {
  testWidgets('shows nothing for its first 300 ms, then the skeleton', (
    tester,
  ) async {
    await pumpComponent(tester, const SkeletonList());
    expect(shown(tester), isFalse);
    await tester.pump(LoadingTiming.quietFor - AppDurations.durationPress);
    expect(shown(tester), isFalse);
    await tester.pump(AppDurations.durationPress);
    expect(shown(tester), isTrue);
  });

  testWidgets('holds its space while it waits, so nothing moves', (
    tester,
  ) async {
    await pumpComponent(tester, const SkeletonList());
    final waiting = tester.getSize(find.byType(SkeletonList));
    await tester.pump(LoadingTiming.quietFor);
    expect(tester.getSize(find.byType(SkeletonList)), waiting);
    expect(waiting.height, greaterThan(0));
  });

  testWidgets('fill blocks in a surface group: circles and text lines', (
    tester,
  ) async {
    await pumpComponent(tester, const SkeletonList(rows: 2));
    await tester.pump(LoadingTiming.quietFor);
    expect(paintedIn(colors.surface), findsOneWidget);
    // Per row: an avatar circle, a title line and a second line.
    final blocks = tester.widgetList<DecoratedBox>(paintedIn(colors.fill));
    expect(blocks.length, 6);
    final corners = blocks
        .map((box) => (box.decoration as BoxDecoration).borderRadius)
        .toSet();
    expect(corners, {
      BorderRadius.circular(AppRadii.radiusPill),
      BorderRadius.circular(AppRadii.radiusXs),
    });
    expect(
      tester.getSize(find.byType(SkeletonBlock).first),
      const Size.square(AppSizes.avatarSm),
    );
    // The group's hairline sits between the two rows.
    expect(find.byType(Divider), findsOneWidget);
  });

  testWidgets('screen readers hear it once', (tester) async {
    await pumpComponent(
      tester,
      const SkeletonList(semanticLabel: 'Loading events'),
    );
    await tester.pump(LoadingTiming.quietFor);
    expect(find.bySemanticsLabel('Loading events'), findsOneWidget);
  });

  testWidgets('says Loading when the screen gives no label', (tester) async {
    await pumpComponent(tester, const SkeletonList());
    await tester.pump(LoadingTiming.quietFor);
    expect(find.bySemanticsLabel('Loading'), findsOneWidget);
  });

  for (final scale in [1.0, largestText]) {
    testWidgets('a skeleton row is as tall as the real row at text size '
        '$scale', (tester) async {
      await pumpComponent(
        tester,
        const AppListGroup(children: [SkeletonRow(), realRow]),
        textScale: scale,
      );
      expect(
        tester.getSize(find.byType(SkeletonRow)).height,
        tester.getSize(find.byType(AppListRow)).height,
      );
    });
  }

  testWidgets('a text line is a line of its style tall', (tester) async {
    await pumpComponent(
      tester,
      const SkeletonText(style: AppTextStyles.title2, widthFactor: 0.5),
      textScale: largestText,
    );
    final style = AppTextStyles.title2;
    expect(
      tester.getSize(find.byType(SkeletonText)).height,
      closeTo(style.fontSize! * style.height! * largestText, 0.01),
    );
    expect(
      tester.getSize(find.byType(SkeletonBlock)).height,
      style.fontSize! * largestText,
    );
  });

  for (final width in [smallPhone, largePhone]) {
    testWidgets('nothing overflows at $width wide and the largest text', (
      tester,
    ) async {
      await pumpComponent(
        tester,
        const SkeletonList(rows: 4),
        width: width,
        textScale: largestText,
      );
      await tester.pump(LoadingTiming.quietFor);
      expect(tester.takeException(), isNull);
    });
  }
}
