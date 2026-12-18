part of '../theme_generator.dart';

// -------------------------------------------------- numbers and motion

String _doubles(
  Map<String, dynamic> tokens, {
  required String group,
  required String className,
  required String about,
}) {
  final out = StringBuffer()
    ..write(_header)
    ..writeln()
    ..write(_doc(about, ''))
    ..writeln('abstract final class $className {');
  var first = true;
  for (final t in _tokens(tokens, group)) {
    if (!first) out.writeln();
    first = false;
    out
      ..write(_doc(t['usage'] as String?, '  '))
      ..writeln(
        '  static const double ${camel(t['name'] as String)} = '
        '${_num(_px(t['value'] as String))};',
      );
  }
  out.writeln('}');
  return out.toString();
}

String _motion(Map<String, dynamic> tokens) {
  final out = StringBuffer()
    ..write(_header)
    ..writeln()
    ..writeln("import 'package:flutter/animation.dart';")
    ..writeln()
    ..writeln('/// The easing curves. Nothing moves on any other.')
    ..writeln('abstract final class AppEasing {');
  var first = true;
  for (final t in _tokens(tokens, 'easing')) {
    final m = RegExp(
      r'^cubic-bezier\(([^)]*)\)$',
    ).firstMatch((t['value'] as String).trim());
    if (m == null) throw FormatException('Unknown curve "${t['value']}"');
    final points = m
        .group(1)!
        .split(',')
        .map((p) => _num(double.parse(p.trim())))
        .join(', ');
    if (!first) out.writeln();
    first = false;
    out
      ..write(_doc(t['usage'] as String?, '  '))
      ..writeln(
        '  static const Cubic ${camel(t['name'] as String)} = Cubic($points);',
      );
  }
  out
    ..writeln('}')
    ..writeln()
    ..writeln('/// The durations. Nothing moves for any other length of time.')
    ..writeln('abstract final class AppDurations {');
  first = true;
  for (final t in _tokens(tokens, 'duration')) {
    final raw = (t['value'] as String).trim();
    if (!raw.endsWith('ms')) {
      throw FormatException('Durations are in ms: "$raw"');
    }
    final ms = int.parse(raw.substring(0, raw.length - 2));
    if (!first) out.writeln();
    first = false;
    out
      ..write(_doc(t['usage'] as String?, '  '))
      ..writeln(
        '  static const Duration ${camel(t['name'] as String)} = '
        'Duration(milliseconds: $ms);',
      );
  }
  out.writeln('}');
  return out.toString();
}

/// The angles (`angle`), in radians for `Transform.rotate`, each written as
/// its degrees so the token's value stays readable: `tilt-sm` 1deg becomes
/// `1 * math.pi / 180`.
String _angles(Map<String, dynamic> tokens) {
  final out = StringBuffer()
    ..write(_header)
    ..writeln()
    ..writeln("import 'dart:math' as math;")
    ..writeln()
    ..writeln('/// The angles, in radians. Nothing turns by any other amount.')
    ..writeln('abstract final class AppAngles {');
  var first = true;
  for (final t in _tokens(tokens, 'angle')) {
    final raw = (t['value'] as String).trim();
    if (!raw.endsWith('deg')) {
      throw FormatException('Angles are in deg: "$raw"');
    }
    final degrees = double.parse(raw.substring(0, raw.length - 3));
    if (!first) out.writeln();
    first = false;
    out
      ..write(_doc(t['usage'] as String?, '  '))
      ..writeln(
        '  static const double ${camel(t['name'] as String)} = '
        '${_num(degrees)} * math.pi / 180;',
      );
  }
  out.writeln('}');
  return out.toString();
}
