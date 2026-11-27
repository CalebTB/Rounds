import 'package:cupertino_ui/cupertino_ui.dart'
    show GlobalCupertinoLocalizations;
import 'package:flutter_localizations/flutter_localizations.dart'
    show GlobalWidgetsLocalizations;
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import 'core/config/app_config.dart';
import 'core/navigation/app_router.dart';
import 'core/theme/theme.dart';
import 'core/widgets/widgets.dart' show appPageTransitions;
import 'l10n/generated/app_localizations.dart';

/// The app root: theme, strings and the router.
///
/// Light first: there is no darkTheme until the dark sprint.
class App extends ConsumerWidget {
  const App({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    return MaterialApp.router(
      title: AppConfig.appName,
      debugShowCheckedModeBanner: false,
      // Motion 10's push for every screen the router opens.
      theme: AppTheme.light.copyWith(pageTransitionsTheme: appPageTransitions),
      // Listed here, not taken from AppLocalizations.localizationsDelegates:
      // the generated list still names the delegates Flutter moved into
      // material_ui and cupertino_ui.
      localizationsDelegates: const [
        AppLocalizations.delegate,
        GlobalMaterialLocalizations.delegate,
        GlobalCupertinoLocalizations.delegate,
        GlobalWidgetsLocalizations.delegate,
      ],
      supportedLocales: AppLocalizations.supportedLocales,
      routerConfig: ref.watch(routerProvider),
    );
  }
}
