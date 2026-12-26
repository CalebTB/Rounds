/// Writes the words, and on iPhone the design tokens, that the native parts
/// use when a notification is answered with the app closed (act-1). They are
/// Swift and Kotlin with no Flutter in them, so they can't read the strings
/// file or the theme.
///
/// Run from the repo root: dart run tool/generate_native.dart
///
/// Everything but [main] is a pure function, so a test can check the
/// committed files are fresh.
library;

import 'dart:convert';
import 'dart:io';

import 'theme_generator.dart' show camel;

const wordsPath = 'lib/l10n/app_en.arb';
const tokensPath = 'design/tokens.json';
const configPath = 'lib/core/config/app_config.dart';

const swiftDir = 'ios/NotificationContent/Generated';
const kotlinDir = 'android/app/src/main/kotlin/com/calebbyers/rounds/generated';

/// The words these files hold start with this. One that goes on with
/// `Iphone` or `Android` is for that phone alone; any other is for both.
const wordsPrefix = 'answerNote';

/// The Notifications list's words for how long ago something came, which the
/// opened iPhone notification's top line shares.
const agoWords = [
  'inboxMinutesAgo',
  'inboxHoursAgo',
  'inboxYesterday',
  'inboxLastWeek',
];

void main() {
  final files = generateNativeFiles(
    wordsJson: File(wordsPath).readAsStringSync(),
    tokensJson: File(tokensPath).readAsStringSync(),
    configDart: File(configPath).readAsStringSync(),
  );
  for (final entry in files.entries) {
    File(entry.key)
      ..createSync(recursive: true)
      ..writeAsStringSync(entry.value);
    stdout.writeln('wrote ${entry.key}');
  }
}

/// Returns every generated file, keyed by its repo-relative path.
Map<String, String> generateNativeFiles({
  required String wordsJson,
  required String tokensJson,
  required String configDart,
}) {
  final words = jsonDecode(wordsJson) as Map<String, dynamic>;
  final tokens = jsonDecode(tokensJson) as Map<String, dynamic>;
  final appName = _appName(configDart);
  return {
    '$swiftDir/AnswerWords.swift': _swiftWords([
      ..._answerWords(words, phone: 'Iphone', other: 'Android'),
      for (final key in agoWords) _Word.read(words, key, prefix: 'inbox'),
    ], appName),
    '$swiftDir/RoundsTokens.swift': _swiftTokens(tokens),
    '$kotlinDir/AnswerWords.kt': _kotlinWords(
      _answerWords(words, phone: 'Android', other: 'Iphone'),
      appName,
    ),
  };
}

String _header(String source) =>
    '// GENERATED from $source by tool/generate_native.dart.\n'
    '// Do not edit. Change it there, then run: dart run tool/generate_native.dart\n';

// ------------------------------------------------------------------ words

/// The app's name, from the one place it is written.
String _appName(String configDart) {
  final match = RegExp(
    r"static const appName = '([^'\\$]+)';",
  ).firstMatch(configDart);
  if (match == null) throw const FormatException('No appName in $configPath');
  return match.group(1)!;
}

/// The words for [phone], in the strings file's order.
List<_Word> _answerWords(
  Map<String, dynamic> words, {
  required String phone,
  required String other,
}) => [
  for (final key in words.keys)
    if (key.startsWith(wordsPrefix) && !key.startsWith('$wordsPrefix$other'))
      _Word.read(
        words,
        key,
        prefix: key.startsWith('$wordsPrefix$phone')
            ? '$wordsPrefix$phone'
            : wordsPrefix,
      ),
];

/// One entry of the strings file: its name without the prefix, its words, and
/// what goes in them.
class _Word {
  _Word(this.name, this.forms, this.count, this.values);

  factory _Word.read(
    Map<String, dynamic> words,
    String key, {
    required String prefix,
  }) {
    final text = words[key];
    if (text is! String) throw FormatException('$wordsPath: no "$key"');
    final rest = key.substring(prefix.length);
    final name = rest[0].toLowerCase() + rest.substring(1);
    final plural = _onePlural.firstMatch(text);
    if (plural == null) {
      final values = _valuesIn(key, text)..remove(_appNameValue);
      return _Word(name, [text], null, values);
    }
    final count = plural.group(1)!;
    final forms = [plural.group(2)!, plural.group(3)!];
    for (final form in forms) {
      if (_valuesIn(key, form).any((value) => value != count)) {
        throw FormatException('$wordsPath: "$key" counts more than one thing');
      }
    }
    return _Word(name, forms, count, []);
  }

  final String name;

  /// The words, or the words for one and then for any other number.
  final List<String> forms;

  /// The number the two [forms] choose by, or null for plain words.
  final String? count;

  /// The text that goes in, in the order it is first read.
  final List<String> values;
}

const _appNameValue = 'appName';

/// `{n, plural, =1{…} other{…}}`, the only plural these files know.
final _onePlural = RegExp(
  r'^\{(\w+), plural, =1\{([^{}]*)\} other\{((?:[^{}]|\{\w+\})*)\}\}$',
);
final _value = RegExp(r'\{([A-Za-z]\w*)\}');

List<String> _valuesIn(String key, String text) {
  if (text.replaceAll(_value, '').contains(RegExp('[{}]'))) {
    throw FormatException(
      '$wordsPath: "$key" has more than plain {placeholders}: $text',
    );
  }
  return {for (final m in _value.allMatches(text)) m.group(1)!}.toList();
}

/// [text] as the inside of a string literal, each value written by [value].
String _literal(
  String text,
  String appName, {
  required String escaped,
  required String Function(String name) value,
}) {
  final special = RegExp('[$escaped]');
  return text
      .replaceAll('{$_appNameValue}', appName)
      .replaceAllMapped(special, (m) => '\\${m[0]}')
      .replaceAll('\n', r'\n')
      .replaceAllMapped(_value, (m) => value(m.group(1)!));
}

String _swiftWords(List<_Word> words, String appName) {
  String quoted(String text) {
    final inside = _literal(
      text,
      appName,
      escaped: r'\\"',
      value: (name) => '\\($name)',
    );
    return '"$inside"';
  }

  final out = StringBuffer()
    ..write(_header(wordsPath))
    ..writeln()
    ..writeln('/// What an opened notification says.')
    ..writeln('enum AnswerWords {')
    ..writeln('    static let appName = ${quoted(appName)}');
  for (final word in words) {
    final count = word.count;
    if (count != null) {
      out
        ..writeln('    static func ${word.name}($count: Int) -> String {')
        ..writeln('        $count == 1')
        ..writeln('            ? ${quoted(word.forms.first)}')
        ..writeln('            : ${quoted(word.forms.last)}')
        ..writeln('    }');
    } else if (word.values.isEmpty) {
      out.writeln('    static let ${word.name} = ${quoted(word.forms.single)}');
    } else {
      final values = word.values.map((v) => '$v: String').join(', ');
      out
        ..writeln('    static func ${word.name}($values) -> String {')
        ..writeln('        ${quoted(word.forms.single)}')
        ..writeln('    }');
    }
  }
  out.writeln('}');
  return out.toString();
}

String _kotlinWords(List<_Word> words, String appName) {
  final out = StringBuffer()
    ..write(_header(wordsPath))
    ..writeln('package com.calebbyers.rounds.generated')
    ..writeln()
    ..writeln('/** What a notification with answers on it says. */')
    ..writeln('internal object AnswerWords {');
  for (final word in words) {
    final inside = _literal(
      word.forms.single,
      appName,
      escaped: r'\\"$',
      value: (name) => '\${$name}',
    );
    if (word.values.isEmpty) {
      out.writeln('    const val ${word.name} = "$inside"');
    } else {
      final values = word.values.map((v) => '$v: String').join(', ');
      out
        ..writeln('    fun ${word.name}($values): String =')
        ..writeln('        "$inside"');
    }
  }
  out.writeln('}');
  return out.toString();
}

// ----------------------------------------------------------------- tokens

String _swiftTokens(Map<String, dynamic> tokens) {
  final out = StringBuffer()
    ..write(_header(tokensPath))
    ..writeln()
    ..writeln('import UIKit')
    ..writeln()
    ..writeln('/// The colours. Each follows the phone between light and dark.')
    ..writeln('enum RoundsColors {');
  final colours = {
    for (final t in _group(tokens, 'color')) t['name'] as String: t['value'],
  };
  for (final name in colours.keys) {
    out.writeln(
      '    static let ${camel(name)} = color('
      'light: ${_argb(colours, name, 'light')}, '
      'dark: ${_argb(colours, name, 'dark')})',
    );
  }
  out
    ..writeln()
    ..writeln(
      '    private static func color(light: UInt32, dark: UInt32) -> UIColor {',
    )
    ..writeln('        UIColor { traits in')
    ..writeln(
      '            let argb = traits.userInterfaceStyle == .dark ? dark : light',
    )
    ..writeln('            return UIColor(')
    ..writeln('                red: CGFloat(argb >> 16 & 0xFF) / 255,')
    ..writeln('                green: CGFloat(argb >> 8 & 0xFF) / 255,')
    ..writeln('                blue: CGFloat(argb & 0xFF) / 255,')
    ..writeln('                alpha: CGFloat(argb >> 24) / 255')
    ..writeln('            )')
    ..writeln('        }')
    ..writeln('    }')
    ..writeln('}');
  _swiftNumbers(out, tokens, 'spacing', 'RoundsSpacing', 'The spacing steps.');
  _swiftNumbers(out, tokens, 'radius', 'RoundsRadii', 'The corner radii.');
  _swiftNumbers(
    out,
    tokens,
    'size',
    'RoundsSizes',
    'The sizes. Every height is a minimum: it grows with the text size.',
  );
  _swiftTextStyles(out, tokens);
  _swiftMotion(out, tokens);
  return out.toString();
}

void _swiftNumbers(
  StringBuffer out,
  Map<String, dynamic> tokens,
  String group,
  String type,
  String about,
) {
  out
    ..writeln()
    ..writeln('/// $about')
    ..writeln('enum $type {');
  for (final t in _group(tokens, group)) {
    final value = _number(t['value'] as String, 'px');
    out.writeln(
      '    static let ${camel(t['name'] as String)}: CGFloat = $value',
    );
  }
  out.writeln('}');
}

/// The styles in the phone's own font. The display face is a file the native
/// part doesn't carry.
void _swiftTextStyles(StringBuffer out, Map<String, dynamic> tokens) {
  out
    ..writeln()
    ..writeln('/// A text style in the phone\'s own font, before the person\'s')
    ..writeln('/// text size is applied.')
    ..writeln('struct RoundsTextStyle {')
    ..writeln('    let size: CGFloat')
    ..writeln('    let lineHeight: CGFloat')
    ..writeln('    let weight: UIFont.Weight')
    ..writeln('    let letterSpacing: CGFloat')
    ..writeln('}')
    ..writeln()
    ..writeln('enum RoundsTextStyles {');
  final groups = (tokens['type'] as Map<String, dynamic>)['groups'] as List;
  for (final group in groups) {
    if (group['family'] != 'sans') continue;
    for (final style in group['styles'] as List) {
      final size = _number(style['fontSize'] as String, 'px');
      final spacing = _number(style['letterSpacing'] as String? ?? '0em', 'em');
      out
        ..writeln(
          '    static let ${camel(style['name'] as String)} = RoundsTextStyle(',
        )
        ..writeln(
          '        size: $size, '
          'lineHeight: ${_number(style['lineHeight'] as String, 'px')}, '
          'weight: ${_weight(style['fontWeight'] as int)}, '
          'letterSpacing: ${_trim(size * spacing)}',
        )
        ..writeln('    )');
    }
  }
  out.writeln('}');
}

String _weight(int weight) => switch (weight) {
  400 => '.regular',
  600 => '.semibold',
  700 => '.bold',
  _ => throw FormatException('No iPhone font weight for $weight'),
};

void _swiftMotion(StringBuffer out, Map<String, dynamic> tokens) {
  out
    ..writeln()
    ..writeln('/// The durations, in seconds.')
    ..writeln('enum RoundsDurations {');
  for (final t in _group(tokens, 'duration')) {
    final seconds = _trim(_number(t['value'] as String, 'ms') / 1000);
    out.writeln(
      '    static let ${camel(t['name'] as String)}: TimeInterval = $seconds',
    );
  }
  out
    ..writeln('}')
    ..writeln()
    ..writeln('/// An easing curve, as the two control points of its Bézier.')
    ..writeln('struct RoundsCurve {')
    ..writeln('    let first: CGPoint')
    ..writeln('    let second: CGPoint')
    ..writeln('}')
    ..writeln()
    ..writeln('enum RoundsCurves {');
  for (final t in _group(tokens, 'easing')) {
    final match = RegExp(
      r'^cubic-bezier\(([^)]*)\)$',
    ).firstMatch((t['value'] as String).trim());
    final points = match?.group(1)!.split(',').map(num.parse).toList();
    if (points == null || points.length != 4) {
      throw FormatException('Unknown curve "${t['value']}"');
    }
    out
      ..writeln('    static let ${camel(t['name'] as String)} = RoundsCurve(')
      ..writeln(
        '        first: CGPoint(x: ${points[0]}, y: ${points[1]}), '
        'second: CGPoint(x: ${points[2]}, y: ${points[3]})',
      )
      ..writeln('    )');
  }
  out.writeln('}');
}

List<Map<String, dynamic>> _group(Map<String, dynamic> tokens, String name) {
  final group = tokens[name] as Map<String, dynamic>?;
  if (group == null) throw FormatException('$tokensPath has no "$name" group');
  return (group['tokens'] as List).cast<Map<String, dynamic>>();
}

/// `16px` in px is 16. Anything in another unit is an error, not a guess.
num _number(String raw, String unit) {
  final value = raw.trim();
  if (!value.endsWith(unit)) {
    throw FormatException('Expected a value in $unit: "$raw"');
  }
  return num.parse(value.substring(0, value.length - unit.length));
}

/// A number as Swift source, to four places: `0.2`, `-0.68`, `0`.
String _trim(num value) => num.parse(
  value.toStringAsFixed(4),
).toString().replaceFirst(RegExp(r'\.0$'), '');

/// The colour [name] in [theme] as 0xAARRGGBB, following `{other-token}`.
String _argb(
  Map<String, Object?> colours,
  String name,
  String theme, [
  Set<String> seen = const {},
]) {
  final value = colours[name];
  final raw = (value is Map ? value[theme] : value) as String?;
  if (raw == null || seen.contains(name)) {
    throw FormatException('Colour token "$name" has no $theme value');
  }
  final other = RegExp(r'^\{([\w-]+)\}$').firstMatch(raw.trim());
  if (other != null) {
    return _argb(colours, other.group(1)!, theme, {...seen, name});
  }
  final hex = RegExp(r'^#([0-9a-fA-F]{6})$').firstMatch(raw.trim());
  if (hex != null) return '0xFF${hex.group(1)!.toUpperCase()}';
  final rgba = RegExp(
    r'^rgba\((\d+),\s*(\d+),\s*(\d+),\s*([\d.]+)\)$',
  ).firstMatch(raw.trim());
  if (rgba == null) throw FormatException('Unknown colour "$raw"');
  final parts = [
    (double.parse(rgba.group(4)!) * 255).round(),
    for (var i = 1; i <= 3; i++) int.parse(rgba.group(i)!),
  ];
  final digits = parts.map((p) => p.toRadixString(16).padLeft(2, '0')).join();
  return '0x${digits.toUpperCase()}';
}
