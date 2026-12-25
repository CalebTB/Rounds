/// Turns design/tokens.json into the theme files in lib/core/theme/generated/,
/// and design/system/themes/themes.json into the themes a group can wear
/// (themes-1).
///
/// Pure functions only, so a test can check the committed files are fresh.
/// Run it with: dart run tool/generate_theme.dart
library;

import 'dart:convert';

part 'theme_generator/colours.dart';
part 'theme_generator/group_themes.dart';
part 'theme_generator/numbers.dart';
part 'theme_generator/text_styles.dart';

/// The themes the app ships, both from the same token names.
const shippedThemes = ['light', 'dark'];

const outputDir = 'lib/core/theme/generated';

/// The tokens, and the themes a group can wear over them.
const tokensPath = 'design/tokens.json';
const themesPath = 'design/system/themes/themes.json';

const _header =
    '// GENERATED from design/tokens.json by tool/generate_theme.dart.\n'
    '// Do not edit. Change the token, then run: dart run tool/generate_theme.dart\n';

/// Returns every generated file, keyed by its repo-relative path:
/// [tokensJson] is tokens.json, [themesJson] themes.json.
Map<String, String> generateThemeFiles(String tokensJson, String themesJson) {
  final tokens = jsonDecode(tokensJson) as Map<String, dynamic>;
  final themes = _groupThemes(themesJson, tokens);
  return {
    '$outputDir/group_theme.dart': _groupThemeEnum(themes),
    '$outputDir/group_theme_colors.dart': _groupThemeColors(tokens, themes),
    '$outputDir/group_theme_shadows.dart': _groupThemeShadows(tokens, themes),
    '$outputDir/app_colors.dart': _colors(tokens),
    '$outputDir/app_shadows.dart': _shadows(tokens),
    '$outputDir/app_text_styles.dart': _textStyles(tokens),
    '$outputDir/app_spacing.dart': _doubles(
      tokens,
      group: 'spacing',
      className: 'AppSpacing',
      about: 'The spacing steps. Margins, padding and gaps use only these.',
    ),
    '$outputDir/app_radii.dart': _doubles(
      tokens,
      group: 'radius',
      className: 'AppRadii',
      about: 'The corner radii.',
    ),
    '$outputDir/app_sizes.dart': _doubles(
      tokens,
      group: 'size',
      className: 'AppSizes',
      about:
          'The sizes. Every height is a minimum: rows, buttons and fields '
          'grow with the text size instead of clipping.',
    ),
    '$outputDir/app_motion.dart': _motion(tokens),
    '$outputDir/app_angles.dart': _angles(tokens),
  };
}

/// `space-4` becomes `space4`, `text-muted` becomes `textMuted`.
String camel(String token) {
  final parts = token.split('-');
  return parts.first +
      parts.skip(1).map((p) => p[0].toUpperCase() + p.substring(1)).join();
}

// ---------------------------------------------------------------- helpers

List<Map<String, dynamic>> _tokens(Map<String, dynamic> tokens, String group) {
  final g = tokens[group] as Map<String, dynamic>?;
  if (g == null) throw FormatException('tokens.json has no "$group" group');
  return [for (final t in g['tokens'] as List) t as Map<String, dynamic>];
}

String _forTheme(Object? value, String theme, String name) {
  if (value is String) return value.trim();
  if (value is Map && value[theme] is String) {
    return (value[theme] as String).trim();
  }
  throw FormatException('Token "$name" has no $theme value');
}

double _px(String raw) {
  final s = raw.trim();
  return double.parse(s.endsWith('px') ? s.substring(0, s.length - 2) : s);
}

/// A number as Dart source: `16`, `1.2059`, `-0.68`.
String _num(double v) {
  if (v == v.roundToDouble()) return v.round().toString();
  var s = v.toStringAsFixed(4);
  while (s.endsWith('0')) {
    s = s.substring(0, s.length - 1);
  }
  return s;
}

/// A doc comment wrapped to 80 columns, or nothing when there is no text.
String _doc(String? text, String indent) {
  if (text == null || text.trim().isEmpty) return '';
  final width = 80 - indent.length - 4;
  final lines = <String>[];
  var line = '';
  for (final word in text.trim().split(RegExp(r'\s+'))) {
    if (line.isNotEmpty && line.length + 1 + word.length > width) {
      lines.add(line);
      line = word;
    } else {
      line = line.isEmpty ? word : '$line $word';
    }
  }
  if (line.isNotEmpty) lines.add(line);
  return lines.map((l) => '$indent/// $l\n').join();
}
