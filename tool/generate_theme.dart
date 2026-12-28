/// Writes lib/core/theme/generated/ from design/tokens.json and
/// design/system/themes/themes.json.
///
/// Run from the repo root: dart run tool/generate_theme.dart
library;

import 'dart:io';

import 'theme_generator.dart';

void main() {
  final tokens = File(tokensPath).readAsStringSync();
  final themes = File(themesPath).readAsStringSync();
  final files = generateThemeFiles(tokens, themes);
  for (final entry in files.entries) {
    File(entry.key)
      ..createSync(recursive: true)
      ..writeAsStringSync(entry.value);
    stdout.writeln('wrote ${entry.key}');
  }
}
