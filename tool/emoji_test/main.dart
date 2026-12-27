import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';
import 'package:rounds/core/theme/theme.dart';
import 'package:rounds/l10n/app_locale.dart';
import 'package:rounds/l10n/generated/app_localizations.dart';

import 'emoji_test_screen.dart';

/// The emoji test (limits-1 Part T): a throwaway app with one screen, to
/// answer on a real iPhone and a real Android phone whether "any emoji"
/// can be built as drawn. Nothing here ships and its branch is never
/// merged.
///
/// It opens straight on the test: no sign-in, no server. Build it with
/// `-t tool/emoji_test/main.dart`.
void main() {
  WidgetsFlutterBinding.ensureInitialized();
  runApp(const ProviderScope(child: EmojiTestApp()));
}

class EmojiTestApp extends StatefulWidget {
  const EmojiTestApp({super.key});

  @override
  State<EmojiTestApp> createState() => _EmojiTestAppState();
}

class _EmojiTestAppState extends State<EmojiTestApp> {
  /// The phone's light or dark to start with, then whichever is picked on
  /// the screen, as Settings' Appearance does in the app.
  ThemeMode _mode = ThemeMode.system;

  @override
  Widget build(BuildContext context) => MaterialApp(
    title: 'Emoji test',
    debugShowCheckedModeBanner: false,
    theme: AppTheme.light,
    darkTheme: AppTheme.dark,
    themeMode: _mode,
    themeAnimationDuration: Duration.zero,
    localizationsDelegates: appLocalizationsDelegates,
    supportedLocales: AppLocalizations.supportedLocales,
    home: EmojiTestScreen(
      mode: _mode,
      onMode: (mode) => setState(() => _mode = mode),
    ),
  );
}
