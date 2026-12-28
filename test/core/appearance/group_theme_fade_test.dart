// Themes piece 1, Part B (Builds 6, Done when 5): the look changes with a
// crossfade when the theme changes or another group is switched to, and
// with a plain cut under Reduce Motion. Light and dark still switch at
// once.
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:rounds/core/appearance/group_theme_fade.dart';
import 'package:rounds/core/appearance/group_theme_providers.dart';
import 'package:rounds/core/theme/theme.dart';
import 'package:rounds/core/widgets/widgets.dart' show appPageTransitions;

/// The look the test shows, changed with [_Shown.wear].
final _shown = NotifierProvider<_Shown, GroupTheme>(_Shown.new);

class _Shown extends Notifier<GroupTheme> {
  @override
  GroupTheme build() => GroupTheme.original;

  void wear(GroupTheme theme) => state = theme;
}

/// What a screen under the fade reads, and how often it was made.
class _Screen extends StatefulWidget {
  const _Screen();

  @override
  State<_Screen> createState() => _ScreenState();
}

class _ScreenState extends State<_Screen> {
  @override
  Widget build(BuildContext context) =>
      ColoredBox(color: context.colors.bg, child: const Text('Home'));
}

Future<ProviderContainer> _pump(
  WidgetTester tester, {
  GroupTheme start = GroupTheme.original,
  ThemeMode mode = ThemeMode.light,
  bool reduceMotion = false,
}) async {
  final container = ProviderContainer(
    overrides: [
      shownGroupThemeProvider.overrideWith((ref) => ref.watch(_shown)),
    ],
  );
  addTearDown(container.dispose);
  container.read(_shown.notifier).wear(start);
  await tester.pumpWidget(_app(container, mode, reduceMotion));
  return container;
}

Widget _app(
  ProviderContainer container,
  ThemeMode mode,
  bool reduceMotion,
) => UncontrolledProviderScope(
  container: container,
  child: MaterialApp(
    theme: AppTheme.light.copyWith(pageTransitionsTheme: appPageTransitions),
    darkTheme: AppTheme.dark.copyWith(pageTransitionsTheme: appPageTransitions),
    themeMode: mode,
    themeAnimationDuration: Duration.zero,
    builder: (context, child) => MediaQuery(
      data: MediaQuery.of(context).copyWith(disableAnimations: reduceMotion),
      child: GroupThemeFade(theme: _made, child: child!),
    ),
    home: const _Screen(),
  ),
);

/// As lib/app.dart makes it: the look plus Motion 10's push.
ThemeData _made(GroupTheme look, Brightness brightness) => AppTheme.of(
  look,
  brightness,
).copyWith(pageTransitionsTheme: appPageTransitions);

ThemeData _theme(WidgetTester tester) =>
    Theme.of(tester.element(find.text('Home')));

AppColors _colours(WidgetTester tester) =>
    _theme(tester).extension<AppColors>()!;

void main() {
  testWidgets('in the app\'s own look the screen reads the app\'s theme, as '
      'it is', (tester) async {
    await _pump(tester);
    expect(_colours(tester), same(AppColors.light));
    expect(
      _theme(tester),
      Theme.of(tester.element(find.byType(GroupThemeFade))),
    );
  });

  testWidgets('a themed group shows in its theme from the first frame, '
      'with the app\'s page transition', (tester) async {
    await _pump(tester, start: GroupTheme.ocean);
    expect(_colours(tester), same(GroupThemeColors.oceanLight));
    expect(
      _theme(tester).extension<AppShadows>(),
      same(GroupThemeShadows.oceanLight),
    );
    expect(_theme(tester).pageTransitionsTheme, appPageTransitions);
    expect(tester.hasRunningAnimations, isFalse);
  });

  testWidgets('a change of theme crossfades over duration-base on '
      'ease-settle, every colour from the old look to the new', (tester) async {
    final container = await _pump(tester, start: GroupTheme.ocean);
    container.read(_shown.notifier).wear(GroupTheme.forest);
    await tester.pump();
    expect(_colours(tester).bg, GroupThemeColors.oceanLight.bg);

    await tester.pump(AppDurations.durationBase * 0.25);
    final t = AppEasing.easeSettle.transform(0.25);
    AppColors between(double t) =>
        GroupThemeColors.oceanLight.lerp(GroupThemeColors.forestLight, t);
    expect(_colours(tester).bg, between(t).bg);
    expect(_colours(tester).plum, between(t).plum);
    expect(_colours(tester).text, between(t).text);
    expect(_theme(tester).scaffoldBackgroundColor, between(t).bg);

    await tester.pump(AppDurations.durationBase * 0.75);
    expect(_colours(tester), same(GroupThemeColors.forestLight));
    // The run ends on the frame after its last one, and nothing is left
    // running.
    await tester.pumpAndSettle();
    expect(tester.hasRunningAnimations, isFalse);
    expect(_colours(tester), same(GroupThemeColors.forestLight));
  });

  testWidgets('it fades from the app\'s own look and back to it', (
    tester,
  ) async {
    final container = await _pump(tester);
    container.read(_shown.notifier).wear(GroupTheme.sunset);
    await tester.pump();
    await tester.pump(AppDurations.durationBase * 0.5);
    final half = AppEasing.easeSettle.transform(0.5);
    expect(
      _colours(tester).bg,
      Color.lerp(AppColors.light.bg, GroupThemeColors.sunsetLight.bg, half),
    );
    await tester.pumpAndSettle();
    expect(_colours(tester), same(GroupThemeColors.sunsetLight));

    container.read(_shown.notifier).wear(GroupTheme.original);
    await tester.pump();
    await tester.pump(AppDurations.durationBase * 0.5);
    expect(
      _colours(tester).bg,
      Color.lerp(GroupThemeColors.sunsetLight.bg, AppColors.light.bg, half),
    );
    await tester.pumpAndSettle();
    expect(_colours(tester), same(AppColors.light));
  });

  testWidgets('the screens under it stay as they are: nothing is built '
      'again from scratch, and no text changes size', (tester) async {
    final container = await _pump(tester, start: GroupTheme.ocean);
    final screen = tester.state(find.byType(_Screen));
    final size = tester.getSize(find.text('Home'));
    container.read(_shown.notifier).wear(GroupTheme.mono);
    await tester.pump();
    for (var i = 0; i < 5; i++) {
      await tester.pump(AppDurations.durationBase * 0.2);
      expect(tester.state(find.byType(_Screen)), same(screen));
      expect(tester.getSize(find.text('Home')), size);
    }
    expect(_colours(tester), same(GroupThemeColors.monoLight));
  });

  testWidgets('a theme picked part-way through a fade starts from the '
      'colours on screen', (tester) async {
    final container = await _pump(tester, start: GroupTheme.ocean);
    container.read(_shown.notifier).wear(GroupTheme.forest);
    await tester.pump();
    await tester.pump(AppDurations.durationBase * 0.5);
    final from = _colours(tester).bg;
    container.read(_shown.notifier).wear(GroupTheme.mono);
    await tester.pump();
    expect(_colours(tester).bg, from);
    await tester.pump(AppDurations.durationBase * 0.5);
    expect(
      _colours(tester).bg,
      Color.lerp(
        from,
        GroupThemeColors.monoLight.bg,
        AppEasing.easeSettle.transform(0.5),
      ),
    );
    await tester.pumpAndSettle();
    expect(_colours(tester), same(GroupThemeColors.monoLight));
  });

  testWidgets('with Reduce Motion the look changes in a plain cut', (
    tester,
  ) async {
    final container = await _pump(
      tester,
      start: GroupTheme.ocean,
      reduceMotion: true,
    );
    container.read(_shown.notifier).wear(GroupTheme.forest);
    await tester.pump();
    expect(_colours(tester), same(GroupThemeColors.forestLight));
    expect(tester.hasRunningAnimations, isFalse);
  });

  testWidgets('light and dark switch at once, in the theme', (tester) async {
    final container = await _pump(tester, start: GroupTheme.ocean);
    await tester.pumpWidget(_app(container, ThemeMode.dark, false));
    expect(_colours(tester), same(GroupThemeColors.oceanDark));
    expect(_theme(tester).brightness, Brightness.dark);
    expect(_theme(tester).extension<SystemLook>(), SystemLook.dark);
    expect(tester.hasRunningAnimations, isFalse);
  });

  testWidgets('a fade that is running when light turns to dark ends there', (
    tester,
  ) async {
    final container = await _pump(tester, start: GroupTheme.ocean);
    container.read(_shown.notifier).wear(GroupTheme.forest);
    await tester.pump();
    await tester.pump(AppDurations.durationBase * 0.5);
    await tester.pumpWidget(_app(container, ThemeMode.dark, false));
    expect(_colours(tester), same(GroupThemeColors.forestDark));
    await tester.pumpAndSettle();
    expect(_colours(tester), same(GroupThemeColors.forestDark));
  });
}
