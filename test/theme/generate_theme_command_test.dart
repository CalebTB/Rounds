import 'dart:convert';
import 'dart:io';

import 'package:flutter_test/flutter_test.dart';

import '../../tool/generate_theme.dart' as generate_theme;
import '../../tool/theme_generator.dart' show themesPath;

/// The generated colours file, from the repo root or a copy of it.
const coloursFile = 'lib/core/theme/generated/app_colors.dart';

/// The colours that hold the original plum written out, not as a pointer
/// to `plum`: they stay when plum changes, as they must when a group wears
/// a theme (themes-1, Part A).
const keepsOriginalPlum = {'memberPlum', 'onMemberCoral', 'onMemberLavender'};

void main() {
  test('the rebuild command turns one changed colour in a copy of '
      'tokens.json into AppColors, everywhere that colour is used', () {
    final repo = Directory.current;
    final committed = File(coloursFile).readAsStringSync();

    // Every light colour that is plum today, read from the committed file.
    final plum = RegExp(
      r'\bplum: (Color\(0x[0-9A-F]{8}\))',
    ).firstMatch(committed)!.group(1)!;
    final usesPlum = RegExp(
      r'(\w+): ' + RegExp.escape(plum),
    ).allMatches(committed).map((m) => m.group(1)!).toSet();
    expect(usesPlum, containsAll(['plum', 'text', ...keepsOriginalPlum]));

    // A copy of the repo's tokens.json with plum changed. design/ is not
    // touched.
    final tokens =
        jsonDecode(File('design/tokens.json').readAsStringSync())
            as Map<String, dynamic>;
    final colours = (tokens['color'] as Map<String, dynamic>)['tokens'] as List;
    final token = colours.firstWhere((t) => t['name'] == 'plum') as Map;
    (token['value'] as Map)['light'] = '#123456';
    final copy = Directory.systemTemp.createTempSync('rounds-theme-');
    addTearDown(() => copy.deleteSync(recursive: true));
    File('${copy.path}/design/tokens.json')
      ..createSync(recursive: true)
      ..writeAsStringSync(jsonEncode(tokens));
    // The themes a group can wear are read beside it (themes-1).
    File('${copy.path}/$themesPath')
      ..createSync(recursive: true)
      ..writeAsStringSync(File(themesPath).readAsStringSync());

    // The command as Caleb runs it, `dart run tool/generate_theme.dart`,
    // from the copy's root, so it reads and writes only the copy.
    Directory.current = copy;
    try {
      generate_theme.main();
    } finally {
      Directory.current = repo;
    }

    final rebuilt = File('${copy.path}/$coloursFile').readAsStringSync();
    for (final name in usesPlum.difference(keepsOriginalPlum)) {
      expect(rebuilt, contains('$name: Color(0xFF123456)'), reason: name);
    }
    for (final name in keepsOriginalPlum) {
      expect(rebuilt, contains('$name: $plum'), reason: name);
    }
    expect(plum.allMatches(rebuilt), hasLength(keepsOriginalPlum.length));
    expect(
      File(coloursFile).readAsStringSync(),
      committed,
      reason: 'the repo\'s own theme files must be left alone',
    );
  });
}
