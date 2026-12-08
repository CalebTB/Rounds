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

  testWidgets('a small button that fills its width is as wide as its '
      'column, and still button-sm tall', (tester) async {
    await pumpComponent(
      tester,
      Row(
        children: [
          Expanded(
            child: AppButton(
              label: 'I’m in',
              size: AppButtonSize.small,
              tone: AppButtonTone.accent,
              fillsWidth: true,
              onPressed: () {},
            ),
          ),
        ],
      ),
    );
    final pill = find
        .ancestor(of: find.text('I’m in'), matching: find.byType(DecoratedBox))
        .first;
    expect(
      tester.getSize(pill).width,
      tester.getSize(find.byType(Expanded)).width,
    );
    expect(tester.getSize(pill).height, AppSizes.buttonSm);
  });

  testWidgets('a disabled button is fill with text-subtle', (tester) async {
    await pumpComponent(
      tester,
      const AppButton(label: 'Send code', onPressed: null),
    );
    expect(paintedIn(colors.fill), findsOneWidget);
    expect(inkOf(tester, 'Send code'), colors.textSubtle);
  });

  testWidgets('a disabled button that keeps its tone is painted in the '
      'tone, ignores taps and is heard as disabled (decision 19)', (
    tester,
  ) async {
    final semantics = tester.ensureSemantics();
    await pumpComponent(
      tester,
      const AppButton(
        label: 'Start',
        size: AppButtonSize.small,
        tone: AppButtonTone.accent,
        onPressed: null,
        disabledKeepsTone: true,
      ),
    );
    expect(paintedIn(colors.coral), findsOneWidget);
    expect(paintedIn(colors.fill), findsNothing);
    expect(inkOf(tester, 'Start'), colors.onCoral);
    expect(
      tester.getSemantics(find.byType(Pressable)),
      isSemantics(isButton: true, hasEnabledState: true, isEnabled: false),
    );
    final pressable = tester.widget<Pressable>(find.byType(Pressable));
    expect(pressable.onTap, isNull);
    semantics.dispose();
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

  // At the default text a button is its label, its icon and the board's
  // padding wide (`padding: 0 space-4` small, `0 space-5` medium), as the
  // boards draw Home's Invite and Start and Crew's Invite. Only a button
  // that can load, one with a loading label, keeps room for the loader
  // while it rests, so it doesn't change width when it starts working.
  group('width at the default text', () {
    final buttons = [
      (AppButtonSize.small, null, AppSpacing.space4),
      (AppButtonSize.small, AppIcons.plus, AppSpacing.space4),
      (AppButtonSize.medium, null, AppSpacing.space5),
      (AppButtonSize.medium, AppIcons.retry, AppSpacing.space5),
    ];
    for (final (size, icon, side) in buttons) {
      final what = '${size.name}${icon == null ? '' : ' with an icon'}';
      testWidgets('a $what button that never loads is its label and '
          'padding wide', (tester) async {
        await pumpComponent(
          tester,
          Center(
            child: AppButton(
              label: 'Invite',
              icon: icon,
              size: size,
              onPressed: () {},
            ),
          ),
        );
        final label = tester.getSize(find.text('Invite')).width;
        final iconRoom = icon == null
            ? 0.0
            : AppSizes.iconSm + AppSpacing.space2;
        expect(
          tester.getSize(_pill()).width,
          moreOrLessEquals(label + iconRoom + side * 2),
        );
        expect(find.byType(Visibility), findsOneWidget);
      });

      testWidgets('a $what button that can load keeps room for the loader '
          'while it rests, and its size when it starts', (tester) async {
        Widget button(bool loading) => Center(
          child: AppButton(
            label: 'Invite',
            loadingLabel: 'Invite',
            loading: loading,
            icon: icon,
            size: size,
            onPressed: () {},
          ),
        );
        await pumpComponent(tester, button(false));
        final label = tester.getSize(find.text('Invite').first).width;
        final resting = tester.getSize(_pill());
        expect(
          resting.width,
          moreOrLessEquals(
            label + LoaderSize.button.box + AppSpacing.space2 + side * 2,
          ),
        );
        await pumpComponent(tester, button(true));
        await tester.pump(AppDurations.durationFast);
        expect(tester.getSize(_pill()), resting);
      });
    }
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

/// The button's pill, its painted ground.
Finder _pill() => find
    .descendant(of: find.byType(AppButton), matching: find.byType(DecoratedBox))
    .first;
