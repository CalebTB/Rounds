// Themes piece 1, Part B (Builds 2): Ocean, Forest, Sunset and Mono in the
// app, light and dark, generated from the design system's theme file. The
// app's colours for a theme are the ones its approved boards are drawn
// with (`design/system/themes/<id>.css`), and a theme changes only what
// the file lists.
import 'dart:convert';
import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:rounds/core/theme/theme.dart';

import '../../tool/theme_generator.dart';
import 'worn_theme.dart';

const _modes = {'light': Brightness.light, 'dark': Brightness.dark};

/// `--plum: #0B4A75;` lines of the block for [id] in [mode], by token name.
Map<String, String> _board(String id, String mode) {
  final css = File('design/system/themes/$id.css').readAsStringSync();
  final block = RegExp(
    '\\[data-theme="$id-$mode"\\] \\{(.*?)\\n\\}',
    dotAll: true,
  ).firstMatch(css)!.group(1)!;
  return {
    for (final m in RegExp(r'--([\w-]+):\s*([^;]+);').allMatches(block))
      m.group(1)!: m.group(2)!.trim(),
  };
}

/// A board's colour as the generated files write it: `Color(0xFF0B4A75)`.
String _written(String css) {
  final hex = RegExp(r'^#([0-9a-fA-F]{6})$').firstMatch(css);
  if (hex != null) return 'Color(0xFF${hex.group(1)!.toUpperCase()})';
  final m = RegExp(r'^rgba\((\d+), (\d+), (\d+), ([\d.]+)\)$').firstMatch(css)!;
  String two(int v) => v.toRadixString(16).padLeft(2, '0').toUpperCase();
  final alpha = (double.parse(m.group(4)!) * 255).round();
  return 'Color(0x${two(alpha)}${two(int.parse(m.group(1)!))}'
      '${two(int.parse(m.group(2)!))}${two(int.parse(m.group(3)!))})';
}

/// The body of `static const <name> = <cls>(...);` in [source].
String _const(String source, String name, String cls) {
  final start = source.indexOf('static const $name = $cls(');
  expect(start, isNonNegative, reason: '$name is missing');
  return source.substring(start, source.indexOf('\n  );', start) + 1);
}

void main() {
  final tokensJson = File(tokensPath).readAsStringSync();
  final themesJson = File(themesPath).readAsStringSync();
  final files = generateThemeFiles(tokensJson, themesJson);
  final colours = files['$outputDir/group_theme_colors.dart']!;
  final shadows = files['$outputDir/group_theme_shadows.dart']!;
  final listed = [
    for (final t in (jsonDecode(themesJson) as Map)['themes'] as List)
      t as Map<String, dynamic>,
  ];
  final tokenNames = [
    for (final t
        in ((jsonDecode(tokensJson) as Map)['color'] as Map)['tokens'] as List)
      (t as Map)['name'] as String,
  ];

  test('the app has the app\'s own look and every theme in the file, in '
      'its order', () {
    expect(GroupTheme.values.first, GroupTheme.original);
    expect(
      [for (final theme in groupThemes) theme.name],
      [for (final theme in listed) theme['id']],
    );
    expect(groupThemes.map((t) => t.name), [
      'ocean',
      'forest',
      'sunset',
      'mono',
    ]);
  });

  for (final theme in listed) {
    final id = theme['id'] as String;
    for (final mode in _modes.keys) {
      final constName = '$id${mode[0].toUpperCase()}${mode.substring(1)}';

      test('$id in $mode has every colour its boards are drawn with', () {
        final board = _board(id, mode);
        final body = _const(colours, constName, 'AppColors');
        for (final name in tokenNames) {
          expect(board, contains(name), reason: 'the board has no --$name');
          expect(
            body,
            contains('    ${camel(name)}: ${_written(board[name]!)},\n'),
            reason: '$name in $id $mode',
          );
        }
      });

      test('$id in $mode casts the shadows its boards are drawn with', () {
        final board = _board(id, mode);
        final body = _const(shadows, constName, 'AppShadows');
        for (final name in ['shadow-control', 'shadow-float']) {
          final m = RegExp(
            r'^(\d+) (\d+)px (\d+)px (rgba\(.*\))$',
          ).firstMatch(board[name]!)!;
          expect(
            body,
            contains(
              '    ${camel(name)}: [\n'
              '      BoxShadow(color: ${_written(m.group(4)!)}, '
              'offset: Offset(${m.group(1)}, ${m.group(2)}), '
              'blurRadius: ${m.group(3)}),\n',
            ),
            reason: '$name in $id $mode',
          );
        }
      });

      test('$id in $mode changes only what the theme file lists', () {
        final changed = (theme[mode] as Map<String, dynamic>).keys.toSet();
        final own = RegExp(
          r'static const ' + mode + r' = AppColors\((.*?)\n  \);',
          dotAll: true,
        ).firstMatch(files['$outputDir/app_colors.dart']!)!.group(1)!;
        final body = _const(colours, constName, 'AppColors');
        String line(String from, String name) => RegExp(
          '\n    ${camel(name)}: (Color\\(0x[0-9A-F]{8}\\)),',
        ).firstMatch(from)!.group(1)!;
        for (final name in tokenNames) {
          if (changed.contains(name)) continue;
          expect(line(body, name), line(own, name), reason: name);
        }
      });
    }
  }

  group('whatever theme a group wears', () {
    for (final theme in groupThemes) {
      for (final MapEntry(key: mode, value: brightness) in _modes.entries) {
        final own = GroupThemeColors.of(GroupTheme.original, brightness);
        final worn = GroupThemeColors.of(theme, brightness);

        test('going, maybe, needs a reply and delete stay, in '
            '${theme.name} $mode', () {
          expect(worn.mint, own.mint);
          expect(worn.mintTint, own.mintTint);
          expect(worn.mintInk, own.mintInk);
          expect(worn.sunny, own.sunny);
          expect(worn.sunnyTint, own.sunnyTint);
          expect(worn.sunnyInk, own.sunnyInk);
          expect(worn.coralTint, own.coralTint);
          expect(worn.coralInk, own.coralInk);
          expect(worn.danger, own.danger);
        });

        test('each person\'s colour and the heart stay, in '
            '${theme.name} $mode', () {
          expect(worn.memberPlum, own.memberPlum);
          expect(worn.memberCoral, own.memberCoral);
          expect(worn.onMemberCoral, own.onMemberCoral);
          expect(worn.memberLavender, own.memberLavender);
          expect(worn.onMemberLavender, own.onMemberLavender);
          for (final (ground, ownGround) in [
            (worn.sky, own.sky),
            (worn.rose, own.rose),
            (worn.lime, own.lime),
            (worn.peach, own.peach),
            (worn.berry, own.berry),
            (worn.ocean, own.ocean),
            (worn.pine, own.pine),
            (worn.cocoa, own.cocoa),
            (worn.slate, own.slate),
            (worn.butter, own.butter),
          ]) {
            expect(ground, ownGround);
          }
        });

        test('the brand\'s own colours do change, in ${theme.name} $mode', () {
          expect(worn.plum, isNot(own.plum));
          expect(worn.coral, isNot(own.coral));
          expect(worn.lavender, isNot(own.lavender));
          expect(worn.bg, isNot(own.bg));
          // The light side of Ocean, Forest and Sunset has the app's own
          // white cards (Caleb, Dec 27, 2026).
          if (brightness == Brightness.light && theme != GroupTheme.mono) {
            expect(worn.surface, own.surface);
            expect(worn.raised, own.raised);
          } else {
            expect(worn.surface, isNot(own.surface));
          }
          expect(worn.text, isNot(own.text));
        });
      }
    }
  });

  test('accent-on-primary is coral in the app\'s own light look, and a '
      'lighter coral in dark (Caleb, Dec 28, 2026)', () {
    expect(AppColors.light.accentOnPrimary, AppColors.light.coral);
    expect(AppColors.dark.accentOnPrimary, AppColors.dark.coralInk);
  });

  group('AppTheme.of', () {
    test('the app\'s own look is the theme the app has always had', () {
      expect(
        AppTheme.of(GroupTheme.original, Brightness.light),
        same(AppTheme.light),
      );
      expect(
        AppTheme.of(GroupTheme.original, Brightness.dark),
        same(AppTheme.dark),
      );
      expect(AppTheme.light.extension<AppColors>(), AppColors.light);
      expect(AppTheme.dark.extension<AppShadows>(), AppShadows.dark);
    });

    for (final theme in groupThemes) {
      for (final MapEntry(key: mode, value: brightness) in _modes.entries) {
        test('${theme.name} $mode carries its colours and shadows, and the '
            'phone\'s pieces for $mode', () {
          final data = AppTheme.of(theme, brightness);
          final c = GroupThemeColors.of(theme, brightness);
          expect(data.brightness, brightness);
          expect(data.extension<AppColors>(), same(c));
          expect(
            data.extension<AppShadows>(),
            same(GroupThemeShadows.of(theme, brightness)),
          );
          expect(
            data.extension<SystemLook>(),
            brightness == Brightness.light ? SystemLook.light : SystemLook.dark,
          );
          expect(data.scaffoldBackgroundColor, c.bg);
          expect(data.colorScheme.primary, c.plum);
          expect(data.colorScheme.secondary, c.coral);
          expect(data.textTheme.bodyMedium!.color, c.text);
          // Only colours change: every text style keeps its size.
          final own = AppTheme.of(GroupTheme.original, brightness);
          expect(
            data.textTheme.bodyMedium!.fontSize,
            own.textTheme.bodyMedium!.fontSize,
          );
        });
      }
    }
  });

  group('GroupTheme.named', () {
    test('reads each theme by its id in the theme file', () {
      for (final theme in GroupTheme.values) {
        expect(GroupTheme.named(theme.name), theme);
      }
    });

    test('no pick, and a theme this build doesn\'t know, is the app\'s own '
        'look', () {
      expect(GroupTheme.named(null), GroupTheme.original);
      expect(GroupTheme.named(''), GroupTheme.original);
      expect(GroupTheme.named('christmas'), GroupTheme.original);
    });
  });

  group('the generator', () {
    Map<String, dynamic> themes() =>
        jsonDecode(themesJson) as Map<String, dynamic>;

    test('turns one changed colour in the theme file into that theme only', () {
      final changed = themes();
      ((changed['themes'] as List).first as Map)['light']['plum'] = '#123456';
      final out = generateThemeFiles(
        tokensJson,
        jsonEncode(changed),
      )['$outputDir/group_theme_colors.dart']!;
      expect(
        _const(out, 'oceanLight', 'AppColors'),
        contains('plum: Color(0xFF123456)'),
      );
      expect('0xFF123456'.allMatches(out), hasLength(1));
    });

    test('stops at a theme that changes a colour the tokens don\'t have', () {
      final wrong = themes();
      ((wrong['themes'] as List).first as Map)['light']['plumm'] = '#123456';
      expect(
        () => generateThemeFiles(tokensJson, jsonEncode(wrong)),
        throwsFormatException,
      );
    });

    test('stops at two themes with one id, and at one named as the app\'s '
        'own look', () {
      for (final id in ['forest', 'original', 'Sun set']) {
        final wrong = themes();
        ((wrong['themes'] as List).first as Map)['id'] = id;
        expect(
          () => generateThemeFiles(tokensJson, jsonEncode(wrong)),
          throwsFormatException,
          reason: id,
        );
      }
    });
  });
}
