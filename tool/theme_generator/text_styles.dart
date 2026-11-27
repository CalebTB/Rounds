part of '../theme_generator.dart';

// ------------------------------------------------------------ text styles

String _textStyles(Map<String, dynamic> tokens) {
  final type = tokens['type'] as Map<String, dynamic>;
  final fonts = [
    for (final f in type['fonts'] as List) f as Map<String, dynamic>,
  ];
  final families = type['families'] as Map<String, dynamic>;
  final out = StringBuffer()
    ..write(_header)
    ..writeln()
    ..writeln("import 'package:flutter/painting.dart';")
    ..writeln()
    ..writeln('/// The named text styles, and nothing between them.')
    ..writeln('///')
    ..writeln(
      '/// Styles in the `sans` family name no font, so the phone uses its own:',
    )
    ..writeln(
      '/// SF on iPhone, Roboto on Android. None sets a colour; the theme does.',
    )
    ..writeln('abstract final class AppTextStyles {');
  var first = true;
  for (final group in type['groups'] as List) {
    final familyKey = group['family'] as String;
    final bundled = _bundledFont(families[familyKey] as String, fonts);
    for (final s in group['styles'] as List) {
      final style = s as Map<String, dynamic>;
      final size = _px(style['fontSize'] as String);
      final lineHeight = _px(style['lineHeight'] as String);
      final weight = style['fontWeight'] as int;
      if (!first) out.writeln();
      first = false;
      out
        ..write(_doc(style['usage'] as String?, '  '))
        ..writeln(
          '  static const TextStyle ${camel(style['name'] as String)} = TextStyle(',
        );
      if (bundled != null) {
        out.writeln("    fontFamily: '${bundled['family']}',");
      }
      out
        ..writeln('    fontSize: ${_num(size)},')
        ..writeln('    height: ${_num(lineHeight / size)},')
        ..writeln('    leadingDistribution: TextLeadingDistribution.even,')
        ..writeln('    fontWeight: FontWeight.w$weight,')
        ..writeln(
          '    letterSpacing: ${_num(_letterSpacing(style['letterSpacing'], size))},',
        );
      if (bundled != null && (bundled['weight'] as String).contains(' ')) {
        final optical = style['opticalSize'];
        out.writeln('    fontVariations: [');
        out.writeln("      FontVariation('wght', $weight),");
        if (optical != null) {
          out.writeln("      FontVariation('opsz', $optical),");
        }
        out.writeln('    ],');
      }
      out.writeln('  );');
    }
  }
  out.writeln('}');
  return out.toString();
}

/// The bundled font a CSS family list starts with, or null for the system font.
Map<String, dynamic>? _bundledFont(
  String cssFamilies,
  List<Map<String, dynamic>> fonts,
) {
  final firstName = cssFamilies.split(',').first.trim().replaceAll('"', '');
  for (final f in fonts) {
    if (f['family'] == firstName) return f;
  }
  return null;
}

double _letterSpacing(Object? raw, double fontSize) {
  if (raw == null) return 0;
  final s = raw as String;
  if (s.endsWith('em')) {
    return double.parse(s.substring(0, s.length - 2)) * fontSize;
  }
  return _px(s);
}
