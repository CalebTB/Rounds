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
