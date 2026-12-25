import 'dart:convert';
import 'dart:io';

import 'package:flutter_test/flutter_test.dart';

import '../../tool/theme_generator.dart';

void main() {
  final tokensJson = File(tokensPath).readAsStringSync();
  final themesJson = File(themesPath).readAsStringSync();

  test('the committed theme files match design/tokens.json and the themes '
      'in design/system/themes/themes.json', () {
    final files = generateThemeFiles(tokensJson, themesJson);
    for (final entry in files.entries) {
      expect(
        File(entry.key).readAsStringSync(),
        entry.value,
        reason:
            '${entry.key} is out of date. '
            'Run: dart run tool/generate_theme.dart',
      );
    }
  });

  test(
    'changing one colour changes it, and every colour that refers to it',
    () {
      final tokens = jsonDecode(tokensJson) as Map<String, dynamic>;
      final colours =
          (tokens['color'] as Map<String, dynamic>)['tokens'] as List;
      final plum = colours.firstWhere((t) => t['name'] == 'plum') as Map;
      (plum['value'] as Map)['light'] = '#123456';

      final out = generateThemeFiles(
        jsonEncode(tokens),
        themesJson,
      )['lib/core/theme/generated/app_colors.dart']!;

      expect(out, contains('plum: Color(0xFF123456)'));
      // text, on-coral, on-sunny and on-mint are {plum} in light.
      expect(out, contains('text: Color(0xFF123456)'));
      expect(out, contains('onCoral: Color(0xFF123456)'));
      // The member colours are written out, so they keep the original plum
      // when plum changes, as they must when a group wears a theme
      // (themes-1, Part A). Nothing else keeps it.
      expect(out, contains('memberPlum: Color(0xFF2A1745)'));
      expect(out, contains('onMemberCoral: Color(0xFF2A1745)'));
      expect(out, contains('onMemberLavender: Color(0xFF2A1745)'));
      expect('0xFF2A1745'.allMatches(out), hasLength(3));
    },
  );

  test('angles come out in radians, written as their degrees', () {
    final out = generateThemeFiles(
      tokensJson,
      themesJson,
    )['lib/core/theme/generated/app_angles.dart']!;
    expect(out, contains('static const double tiltSm = 1 * math.pi / 180;'));
    expect(out, contains('static const double tiltMd = 1.5 * math.pi / 180;'));
    expect(
      out,
      contains('static const double confettiTurn = 45 * math.pi / 180;'),
    );
  });

  test('token names stay the same, in camelCase', () {
    expect(camel('space-4'), 'space4');
    expect(camel('duration-base'), 'durationBase');
    expect(camel('ease-settle'), 'easeSettle');
    expect(camel('on-plum-muted'), 'onPlumMuted');
  });
}
