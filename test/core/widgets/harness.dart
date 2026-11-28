import 'package:cupertino_ui/cupertino_ui.dart'
    show GlobalCupertinoLocalizations;
import 'package:flutter_localizations/flutter_localizations.dart'
    show GlobalWidgetsLocalizations;
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:rounds/core/theme/theme.dart';
import 'package:rounds/core/widgets/widgets.dart' show appPageTransitions;
import 'package:rounds/l10n/generated/app_localizations.dart';

/// The small and the large phone the build rules name.
const double smallPhone = 320;
const double largePhone = 430;

/// The largest text size the components are checked at.
const double largestText = 2;

/// Pumps [child] on the light theme with the strings file, on a phone
/// [width] by [height] points with the [safeArea] insets, at [textScale]
/// times the text size, inside a
/// scrolling page with the screen's side margins. [around] wraps the page,
/// for components that need a host such as `ToastHost`. With [inList]
/// false the component is the page itself, for one that scrolls.
Future<void> pumpComponent(
  WidgetTester tester,
  Widget child, {
  double width = 390,
  double height = 844,
  FakeViewPadding safeArea = FakeViewPadding.zero,
  double textScale = 1,
  bool reduceMotion = false,
  bool margins = true,
  bool inList = true,
  TargetPlatform platform = TargetPlatform.iOS,
  Widget Function(Widget page)? around,
}) async {
  tester.view
    ..devicePixelRatio = 1
    ..physicalSize = Size(width, height)
    ..padding = safeArea
    ..viewPadding = safeArea;
  addTearDown(tester.view.reset);
  final Widget list = inList
      ? ListView(
          padding: margins
              ? const EdgeInsets.all(AppSpacing.space4)
              : EdgeInsets.zero,
          children: [child],
        )
      : child;
  await tester.pumpWidget(
    MaterialApp(
      // As lib/app.dart applies it: the theme plus Motion 10's push.
      theme: AppTheme.light.copyWith(
        platform: platform,
        pageTransitionsTheme: appPageTransitions,
      ),
      localizationsDelegates: const [
        AppLocalizations.delegate,
        GlobalMaterialLocalizations.delegate,
        GlobalCupertinoLocalizations.delegate,
        GlobalWidgetsLocalizations.delegate,
      ],
      supportedLocales: AppLocalizations.supportedLocales,
      builder: (context, page) => MediaQuery(
        data: MediaQuery.of(context).copyWith(
          textScaler: TextScaler.linear(textScale),
          disableAnimations: reduceMotion,
        ),
        child: page!,
      ),
      home: Scaffold(body: (around ?? (page) => page)(list)),
    ),
  );
}

/// The light theme's colours, for checking what a component painted.
const AppColors colors = AppColors.light;

/// Finds a box painted in [color]. Containers paint through a
/// DecoratedBox, so this finds each painted box once.
Finder paintedIn(Color color) => find.byWidgetPredicate(
  (widget) =>
      widget is DecoratedBox &&
      widget.decoration is BoxDecoration &&
      (widget.decoration as BoxDecoration).color == color,
);

/// The colour of the text [text]. A button lays out its idle and working
/// faces together, so the first match is the one shown.
Color? inkOf(WidgetTester tester, String text) =>
    tester.widget<Text>(find.text(text).first).style?.color;
