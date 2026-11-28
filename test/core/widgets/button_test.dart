import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:rounds/core/theme/theme.dart';
import 'package:rounds/core/widgets/widgets.dart';

import 'harness.dart';

void main() {
  testWidgets('a primary button is plum with on-plum words', (tester) async {
    await pumpComponent(
      tester,
      AppButton(label: 'Create event', onPressed: () {}),
    );
    expect(paintedIn(colors.plum), findsOneWidget);
    expect(inkOf(tester, 'Create event'), colors.onPlum);
    expect(
      tester.getSize(find.byType(AppButton)).height,
      greaterThanOrEqualTo(AppSizes.buttonLg),
    );
  });

  testWidgets('each tone paints its own ground', (tester) async {
    await pumpComponent(
      tester,
      Column(
        children: [
          AppButton(
            label: 'Get started',
            tone: AppButtonTone.accent,
            onPressed: () {},
          ),
          AppButton(
            label: 'Chip in',
            tone: AppButtonTone.sunny,
            size: AppButtonSize.small,
            onPressed: () {},
          ),
          AppButton(
            label: 'Delete account',
            tone: AppButtonTone.danger,
            onPressed: () {},
          ),
        ],
      ),
    );
    expect(paintedIn(colors.coral), findsOneWidget);
    expect(inkOf(tester, 'Get started'), colors.onCoral);
    expect(paintedIn(colors.sunny), findsOneWidget);
    expect(paintedIn(colors.danger), findsOneWidget);
    expect(inkOf(tester, 'Delete account'), colors.onDanger);
  });

  testWidgets('a small button is drawn button-sm tall, with a tap-min '
      'target, and grows with its label', (tester) async {
    Finder pillOf(String label) => find
        .ancestor(
          of: find.text(label).first,
          matching: find.byType(DecoratedBox),
        )
        .first;
    await pumpComponent(
      tester,
      Align(
        alignment: AlignmentDirectional.centerStart,
        child: AppButton(
          label: 'Invite',
          size: AppButtonSize.small,
          tone: AppButtonTone.accent,
          onPressed: () {},
        ),
      ),
    );
    // As the boards draw it: `min-height: button-sm; padding: 0 space-4`.
    expect(tester.getSize(pillOf('Invite')).height, AppSizes.buttonSm);
    final target = tester.getSize(find.byType(AppButton));
    expect(target.height, greaterThanOrEqualTo(AppSizes.tapMin));
    expect(target.width, greaterThanOrEqualTo(AppSizes.tapMin));

    await pumpComponent(
      tester,
      Align(
        alignment: AlignmentDirectional.centerStart,
        child: AppButton(
          label: 'Invite',
          size: AppButtonSize.small,
          onPressed: () {},
        ),
      ),
      textScale: largestText,
    );
    expect(
      tester.getSize(pillOf('Invite')).height,
      greaterThanOrEqualTo(tester.getSize(find.text('Invite').first).height),
    );
  });

  testWidgets('a disabled button is fill with text-subtle', (tester) async {
    await pumpComponent(
      tester,
      const AppButton(label: 'Send code', onPressed: null),
    );
    expect(paintedIn(colors.fill), findsOneWidget);
    expect(inkOf(tester, 'Send code'), colors.textSubtle);
  });

  group('loading', () {
    testWidgets('ignores taps, shows the loader and says what is happening', (
      tester,
    ) async {
      var taps = 0;
      await pumpComponent(
        tester,
        AppButton(
          label: 'Send code',
          loadingLabel: 'Sending code',
          loading: true,
          onPressed: () => taps++,
        ),
      );
      await tester.tap(find.byType(AppButton), warnIfMissed: false);
      await tester.pump(AppDurations.durationLoader);
      expect(taps, 0);
      expect(find.byType(CirclesLoader), findsOneWidget);
      expect(find.bySemanticsLabel('Sending code'), findsOneWidget);
      expect(find.bySemanticsLabel('Send code'), findsNothing);
      // It keeps the tone; it is not the disabled look.
      expect(paintedIn(colors.plum), findsOneWidget);
    });

    testWidgets('keeps the same size as the idle button', (tester) async {
      Widget button(bool loading) => Center(
        child: AppButton(
          label: 'Pay',
          loadingLabel: 'Paying Jordan',
          loading: loading,
          size: AppButtonSize.medium,
          onPressed: () {},
        ),
      );
      await pumpComponent(tester, button(false));
      final idle = tester.getSize(find.byType(AppButton));
      await pumpComponent(tester, button(true));
      await tester.pump(AppDurations.durationFast);
      expect(tester.getSize(find.byType(AppButton)), idle);
    });

    testWidgets('a tap goes through again once it is done', (tester) async {
      var taps = 0;
      await pumpComponent(
        tester,
        AppButton(label: 'Send code', onPressed: () => taps++),
      );
      await tester.tap(find.byType(AppButton));
      expect(taps, 1);
    });
  });

  testWidgets('an icon button has its label and a tap-min target', (
    tester,
  ) async {
    await pumpComponent(
      tester,
      Align(
        alignment: AlignmentDirectional.centerStart,
        child: AppIconButton(
          icon: AppIcons.bell,
          semanticLabel: 'Notifications, 3 new',
          showDot: true,
          onPressed: () {},
        ),
      ),
    );
    expect(find.bySemanticsLabel('Notifications, 3 new'), findsOneWidget);
    final size = tester.getSize(find.byType(AppIconButton));
    expect(size.width, greaterThanOrEqualTo(AppSizes.tapMin));
    expect(size.height, greaterThanOrEqualTo(AppSizes.tapMin));
    expect(paintedIn(colors.coral), findsOneWidget);
  });

  for (final width in [smallPhone, largePhone]) {
    testWidgets('nothing overflows at $width wide and the largest text', (
      tester,
    ) async {
      await pumpComponent(
        tester,
        Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            AppButton(label: 'Send invites to everyone', onPressed: () {}),
            AppButton(
              label: 'Copy link',
              icon: AppIcons.share,
              size: AppButtonSize.medium,
              tone: AppButtonTone.secondary,
              onPressed: () {},
            ),
            AppButton(
              label: 'Nudge',
              size: AppButtonSize.small,
              tone: AppButtonTone.secondary,
              onPressed: () {},
            ),
            AppButton(
              label: 'Skip for now',
              tone: AppButtonTone.ghost,
              size: AppButtonSize.medium,
              onPressed: () {},
            ),
          ],
        ),
        width: width,
        textScale: largestText,
      );
      expect(tester.takeException(), isNull);
      // The large label wraps rather than truncating.
      expect(
        tester.getSize(find.byType(AppButton).first).height,
        greaterThan(AppSizes.buttonLg),
      );
    });
  }
}
