part of '../theme_generator.dart';

// ------------------------------------------------- the themes a group wears

/// What every group wears until its owner picks a theme, and what a free
/// group wears: the app's own look, straight from tokens.json.
const _ownLook = 'original';

const _themesHeader =
    '// GENERATED from design/tokens.json and design/system/themes/themes.json\n'
    '// by tool/generate_theme.dart.\n'
    '// Do not edit. Change the theme file, then run: dart run tool/generate_theme.dart\n';

/// One theme from themes.json: only the colours it changes, by mode.
class _GroupTheme {
  _GroupTheme(Map<String, dynamic> json)
    : id = json['id'] as String,
      name = json['name'] as String,
      description = json['description'] as String,
      changes = {
        for (final mode in shippedThemes)
          mode: {
            for (final e in (json[mode] as Map<String, dynamic>).entries)
              e.key: (e.value as String).trim(),
          },
      };

  final String id;
  final String name;
  final String description;

  /// By mode (`light`, `dark`), then by token name.
  final Map<String, Map<String, String>> changes;
}

List<_GroupTheme> _groupThemes(String themesJson, Map<String, dynamic> tokens) {
  final json = jsonDecode(themesJson) as Map<String, dynamic>;
  final themes = [
    for (final t in json['themes'] as List)
      _GroupTheme(t as Map<String, dynamic>),
  ];
  final known = {for (final t in _tokens(tokens, 'color')) t['name']};
  final ids = <String>{_ownLook};
  for (final theme in themes) {
    if (!RegExp(r'^[a-z][a-z0-9]*$').hasMatch(theme.id) || !ids.add(theme.id)) {
      throw FormatException('Theme id "${theme.id}" can\'t be used');
    }
    for (final mode in shippedThemes) {
      for (final name in theme.changes[mode]!.keys) {
        if (!known.contains(name)) {
          throw FormatException(
            'Theme "${theme.id}" changes "$name", which tokens.json '
            'doesn\'t have',
          );
        }
      }
    }
  }
  return themes;
}

/// `ocean` in `light` is `oceanLight`.
String _themeConst(String id, String mode) =>
    '$id${mode[0].toUpperCase()}${mode.substring(1)}';

/// The enum of looks: the app's own, then each theme in the file's order.
String _groupThemeEnum(List<_GroupTheme> themes) {
  final out = StringBuffer()
    ..write(_themesHeader)
    ..writeln()
    ..write(
      _doc(
        'The look a group wears: the app\'s own, or one of the themes its '
            'owner can pick with Rounds+. Each has a light and a dark side, '
            'with the same token names (`GroupThemeColors`, '
            '`GroupThemeShadows`, `AppTheme.of`).',
        '',
      ),
    )
    ..writeln('enum GroupTheme {')
    ..write(
      _doc(
        'The app\'s own look, from tokens.json: what a group wears until '
            'its owner picks a theme, and what a free group wears.',
        '  ',
      ),
    )
    ..writeln('  $_ownLook,');
  for (final theme in themes) {
    out
      ..writeln()
      ..write(_doc('${theme.name}. ${theme.description}', '  '))
      ..writeln('  ${theme.id},');
  }
  out
    ..writeln('  ;')
    ..writeln()
    ..write(
      _doc(
        'The look named [id], as a group\'s setting keeps it. '
            '[$_ownLook] for none, and for a name this build doesn\'t know, '
            'so an older app shows a newer theme as the app\'s own look.',
        '  ',
      ),
    )
    ..writeln('  static GroupTheme named(String? id) =>')
    ..writeln(
      '      values.firstWhere((look) => look.name == id, '
      'orElse: () => $_ownLook);',
    )
    ..writeln('}');
  return out.toString();
}

/// Every colour token for each theme and mode: the theme's own value
/// where it changes one, tokens.json's everywhere else.
String _groupThemeColors(
  Map<String, dynamic> tokens,
  List<_GroupTheme> themes,
) {
  final list = _tokens(tokens, 'color');
  final out = StringBuffer()
    ..write(_themesHeader)
    ..writeln()
    ..writeln("import 'package:material_ui/material_ui.dart';")
    ..writeln()
    ..writeln("import 'app_colors.dart';")
    ..writeln("import 'group_theme.dart';")
    ..writeln()
    ..write(
      _doc(
        'The colour tokens of each look a group can wear. A theme changes '
            'only what themes.json lists for it; every other token, the member '
            'and status colours among them, keeps its value from tokens.json.',
        '',
      ),
    )
    ..writeln('abstract final class GroupThemeColors {');
  _writeLookup(out, themes, 'AppColors', 'colours');
  for (final theme in themes) {
    for (final mode in shippedThemes) {
      out
        ..writeln()
        ..writeln('  /// ${theme.name}, $mode.')
        ..writeln('  static const ${_themeConst(theme.id, mode)} = AppColors(');
      for (final t in list) {
        final name = t['name'] as String;
        out.writeln(
          '    ${camel(name)}: '
          'Color(${_hex(_themedColor(list, theme, name, mode))}),',
        );
      }
      out.writeln('  );');
    }
  }
  out.writeln('}');
  return out.toString();
}

int _themedColor(
  List<Map<String, dynamic>> list,
  _GroupTheme theme,
  String name,
  String mode,
) {
  final own = theme.changes[mode]![name];
  return own == null ? _color(list, name, mode) : _parseColor(own);
}

/// The shadow tokens for each theme and mode. themes.json lists colours
/// only: a shadow cast in the app's own ink (`text`) is cast in the
/// theme's ink instead, at the same strength, as the theme's boards draw
/// it. A black shadow, as in dark, stays.
String _groupThemeShadows(
  Map<String, dynamic> tokens,
  List<_GroupTheme> themes,
) {
  final colors = _tokens(tokens, 'color');
  final list = _tokens(tokens, 'shadow');
  final out = StringBuffer()
    ..write(_themesHeader)
    ..writeln()
    ..writeln("import 'package:material_ui/material_ui.dart';")
    ..writeln()
    ..writeln("import 'app_shadows.dart';")
    ..writeln("import 'group_theme.dart';")
    ..writeln()
    ..write(
      _doc(
        'The shadow tokens of each look a group can wear: the app\'s own '
            'shadows, cast in the theme\'s ink where they were cast in the '
            'app\'s.',
        '',
      ),
    )
    ..writeln('abstract final class GroupThemeShadows {');
  _writeLookup(out, themes, 'AppShadows', 'shadows');
  for (final theme in themes) {
    for (final mode in shippedThemes) {
      final ownInk = _color(colors, 'text', mode) & 0x00FFFFFF;
      final themeInk = _themedColor(colors, theme, 'text', mode) & 0x00FFFFFF;
      out
        ..writeln()
        ..writeln('  /// ${theme.name}, $mode.')
        ..writeln(
          '  static const ${_themeConst(theme.id, mode)} = AppShadows(',
        );
      for (final t in list) {
        final name = t['name'] as String;
        final raw = _forTheme(t['value'], mode, name);
        out
          ..writeln('    ${camel(name)}: [')
          ..writeln('      ${_boxShadow(_inInk(raw, ownInk, themeInk))},')
          ..writeln('    ],');
      }
      out.writeln('  );');
    }
  }
  out.writeln('}');
  return out.toString();
}

/// [shadow] with its colour moved from [from] to [to] (each an RGB with no
/// alpha), keeping its strength; as it is when it is cast in another
/// colour.
String _inInk(String shadow, int from, int to) {
  final rgba = RegExp(
    r'rgba\(\s*\d+\s*,\s*\d+\s*,\s*\d+\s*,\s*([\d.]+)\s*\)$',
  ).firstMatch(shadow.trim());
  if (rgba == null) return shadow;
  if (_parseColor(rgba.group(0)!) & 0x00FFFFFF != from) return shadow;
  final r = (to >> 16) & 0xFF;
  final g = (to >> 8) & 0xFF;
  final b = to & 0xFF;
  return '${shadow.trim().substring(0, rgba.start)}'
      'rgba($r, $g, $b, ${rgba.group(1)})';
}

/// `of(theme, brightness)`: the app's own tokens, or a theme's.
void _writeLookup(
  StringBuffer out,
  List<_GroupTheme> themes,
  String cls,
  String what,
) {
  out
    ..writeln('  /// The $what of [theme], light or dark.')
    ..writeln('  static $cls of(GroupTheme theme, Brightness brightness) =>')
    ..writeln('      switch ((theme, brightness)) {');
  for (final mode in shippedThemes) {
    out.writeln(
      '        (GroupTheme.$_ownLook, Brightness.$mode) => $cls.$mode,',
    );
  }
  for (final theme in themes) {
    for (final mode in shippedThemes) {
      out.writeln(
        '        (GroupTheme.${theme.id}, Brightness.$mode) => '
        '${_themeConst(theme.id, mode)},',
      );
    }
  }
  out.writeln('      };');
}
