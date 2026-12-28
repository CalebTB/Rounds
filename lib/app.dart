import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import 'core/appearance/group_theme_fade.dart';
import 'core/appearance/theme_choice_providers.dart';
import 'core/config/app_config.dart';
import 'core/launch/launch_cover.dart';
import 'core/launch/load_in_cover.dart';
import 'core/navigation/app_pushes.dart';
import 'core/navigation/app_router.dart';
import 'core/theme/theme.dart';
import 'core/widgets/widgets.dart' show appPageTransitions;
import 'features/plus/store/plus_store_providers.dart';
import 'l10n/app_locale.dart';
import 'l10n/generated/app_localizations.dart';

/// The app root: theme, strings, the locale and the router, with pushes
/// around every screen (`AppPushes`), the launch over them for the first
/// moments of a cold start (`LaunchCover`: Motions 1 and 25), and the
/// quick load-in over everything on coming back (`LoadInCover`: Motion
/// 26).
///
/// Light and dark from the same tokens (Sprint 14), shown as Settings'
/// Appearance says: the phone's setting (Automatic, the default), or always
/// light, or always dark (`themeChoiceProvider`). A change shows at once:
/// no cross-fade between the themes, so nothing is left half-way.
///
/// Over that, the look of the selected group (themes-1): every screen
/// under `GroupThemeFade` wears the group's theme, light or dark, and
/// crossfades when the theme changes or another group is switched to. The
/// launch and the load-in keep the app's own light look (`KeepLight`).
class App extends ConsumerWidget {
  const App({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final router = ref.watch(routerProvider);
    final themeChoice = ref.watch(themeChoiceProvider);
    ref.watch(plusStoreWatchProvider);
    return MaterialApp.router(
      title: AppConfig.appName,
      debugShowCheckedModeBanner: false,
      theme: _withPush(AppTheme.light),
      darkTheme: _withPush(AppTheme.dark),
      themeMode: themeChoice.mode,
      themeAnimationDuration: Duration.zero,
      // English words, with dates in the order of the phone's region
      // (decision 22).
      localizationsDelegates: appLocalizationsDelegates,
      supportedLocales: AppLocalizations.supportedLocales,
      localeListResolutionCallback: (phone, _) => appLocaleFor(phone),
      routerConfig: router,
      // The theme's status and navigation bar icons over every screen's
      // ground: dark in light, light in dark. A screen on another ground,
      // such as Welcome's plum, puts its own style over this one while it
      // shows. Without a style here the last one set stays, so Welcome's
      // light icons outlived it.
      builder: (context, child) => AnnotatedRegion<SystemUiOverlayStyle>(
        value: context.systemLook.bars,
        child: GroupThemeFade(
          theme: _theme,
          child: LoadInCover(
            child: LaunchCover(
              router: router,
              child: AppPushes(child: child!),
            ),
          ),
        ),
      ),
    );
  }
}

/// [look]'s theme in [brightness], as the app shows it.
ThemeData _theme(GroupTheme look, Brightness brightness) =>
    _withPush(AppTheme.of(look, brightness));

/// [theme] with Motion 10's push between pages.
ThemeData _withPush(ThemeData theme) =>
    theme.copyWith(pageTransitionsTheme: appPageTransitions);
