part of '../theme_generator.dart';

// ---------------------------------------------------------------- colours

String _colors(Map<String, dynamic> tokens) {
  final list = _tokens(tokens, 'color');
  final names = [for (final t in list) camel(t['name'] as String)];
  final out = StringBuffer()
    ..write(_header)
    ..writeln()
    ..writeln("import 'package:material_ui/material_ui.dart';")
    ..writeln()
    ..writeln('/// The colour tokens. Read them with `context.colors`.')
    ..writeln('@immutable')
    ..writeln('class AppColors extends ThemeExtension<AppColors> {')
    ..writeln('  const AppColors({');
  for (final n in names) {
    out.writeln('    required this.$n,');
  }
  out.writeln('  });');
  for (final t in list) {
    out
      ..writeln()
      ..write(_doc(t['usage'] as String?, '  '))
      ..writeln('  final Color ${camel(t['name'] as String)};');
  }
  for (final theme in shippedThemes) {
    out
      ..writeln()
      ..writeln('  /// The $theme theme.')
      ..writeln('  static const $theme = AppColors(');
    for (final t in list) {
      final name = t['name'] as String;
      out.writeln(
        '    ${camel(name)}: Color(${_hex(_color(list, name, theme))}),',
      );
    }
    out.writeln('  );');
  }
  _writeCopyWithAndLerp(
    out,
    'AppColors',
    'Color',
    names,
    (n) => 'Color.lerp($n, other.$n, t)!',
  );
  return out.toString();
}

int _color(
  List<Map<String, dynamic>> list,
  String name,
  String theme, [
  Set<String> seen = const {},
]) {
  if (seen.contains(name)) {
    throw FormatException('Colour tokens refer to each other in a loop: $name');
  }
  final token = list.firstWhere(
    (t) => t['name'] == name,
    orElse: () => throw FormatException('No colour token named "$name"'),
  );
  final raw = _forTheme(token['value'], theme, name);
  final ref = RegExp(r'^\{([\w-]+)\}$').firstMatch(raw);
  if (ref != null) {
    return _color(list, ref.group(1)!, theme, {...seen, name});
  }
  return _parseColor(raw);
}

int _parseColor(String raw) {
  final hex = RegExp(r'^#([0-9a-fA-F]{6})$').firstMatch(raw);
  if (hex != null) return 0xFF000000 | int.parse(hex.group(1)!, radix: 16);
  final rgba = RegExp(
    r'^rgba\(\s*(\d+)\s*,\s*(\d+)\s*,\s*(\d+)\s*,\s*([\d.]+)\s*\)$',
  ).firstMatch(raw);
  if (rgba != null) {
    final a = (double.parse(rgba.group(4)!) * 255).round();
    final r = int.parse(rgba.group(1)!);
    final g = int.parse(rgba.group(2)!);
    final b = int.parse(rgba.group(3)!);
    return (a << 24) | (r << 16) | (g << 8) | b;
  }
  throw FormatException('Unknown colour "$raw"');
}

String _hex(int argb) =>
    '0x${argb.toRadixString(16).padLeft(8, '0').toUpperCase()}';

// ---------------------------------------------------------------- shadows

String _shadows(Map<String, dynamic> tokens) {
  final list = _tokens(tokens, 'shadow');
  final names = [for (final t in list) camel(t['name'] as String)];
  final out = StringBuffer()
    ..write(_header)
    ..writeln()
    ..writeln("import 'package:material_ui/material_ui.dart';")
    ..writeln()
    ..writeln('/// The shadow tokens. Read them with `context.shadows`.')
    ..writeln('@immutable')
    ..writeln('class AppShadows extends ThemeExtension<AppShadows> {')
    ..writeln('  const AppShadows({');
  for (final n in names) {
    out.writeln('    required this.$n,');
  }
  out.writeln('  });');
  for (final t in list) {
    out
      ..writeln()
      ..write(_doc(t['usage'] as String?, '  '))
      ..writeln('  final List<BoxShadow> ${camel(t['name'] as String)};');
  }
  for (final theme in shippedThemes) {
    out
      ..writeln()
      ..writeln('  /// The $theme theme.')
      ..writeln('  static const $theme = AppShadows(');
    for (final t in list) {
      final name = t['name'] as String;
      out
        ..writeln('    ${camel(name)}: [')
        ..writeln('      ${_boxShadow(_forTheme(t['value'], theme, name))},')
        ..writeln('    ],');
    }
    out.writeln('  );');
  }
  _writeCopyWithAndLerp(
    out,
    'AppShadows',
    'List<BoxShadow>',
    names,
    (n) => 'BoxShadow.lerpList($n, other.$n, t)!',
  );
  return out.toString();
}

String _boxShadow(String raw) {
  final m = RegExp(
    r'^(-?[\d.]+)(?:px)?\s+(-?[\d.]+)(?:px)?\s+([\d.]+)(?:px)?'
    r'(?:\s+(-?[\d.]+)(?:px)?)?\s+(rgba\([^)]*\)|#[0-9a-fA-F]{6})$',
  ).firstMatch(raw.trim());
  if (m == null) throw FormatException('Unknown shadow "$raw"');
  final spread = m.group(4) == null
      ? ''
      : ', spreadRadius: ${_num(double.parse(m.group(4)!))}';
  return 'BoxShadow(color: Color(${_hex(_parseColor(m.group(5)!))}), '
      'offset: Offset(${_num(double.parse(m.group(1)!))}, ${_num(double.parse(m.group(2)!))}), '
      'blurRadius: ${_num(double.parse(m.group(3)!))}$spread)';
}

void _writeCopyWithAndLerp(
  StringBuffer out,
  String cls,
  String type,
  List<String> names,
  String Function(String) lerp,
) {
  out
    ..writeln()
    ..writeln('  @override')
    ..writeln('  $cls copyWith({');
  for (final n in names) {
    out.writeln('    $type? $n,');
  }
  out
    ..writeln('  }) {')
    ..writeln('    return $cls(');
  for (final n in names) {
    out.writeln('      $n: $n ?? this.$n,');
  }
  out
    ..writeln('    );')
    ..writeln('  }')
    ..writeln()
    ..writeln('  @override')
    ..writeln('  $cls lerp($cls? other, double t) {')
    ..writeln('    if (other == null) return this;')
    ..writeln('    return $cls(');
  for (final n in names) {
    out.writeln('      $n: ${lerp(n)},');
  }
  out
    ..writeln('    );')
    ..writeln('  }')
    ..writeln('}');
}
