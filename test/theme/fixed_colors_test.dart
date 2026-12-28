// Themes piece 1, Part A (Builds 1): the colours that never change with a
// group's theme have names of their own. Three avatar colours and the
// heart used to borrow the brand's `plum`, `coral` and `lavender`; they
// read `member-plum`, `member-coral` and `member-lavender` now, at the
// same values, so no screen changes look (Done when 1). Part B's four
// real themes are what the group wears here.
import 'dart:convert';
import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:rounds/core/theme/theme.dart';
import 'package:rounds/core/widgets/widgets.dart';

import 'worn_theme.dart';

void main() {
  const looks = {'light': AppColors.light, 'dark': AppColors.dark};

  for (final MapEntry(key: look, value: c) in looks.entries) {
    group('in $look', () {
      test('the member colours are the original plum, coral and lavender', () {
        expect(c.memberPlum, c.plum);
        expect(c.memberCoral, c.coral);
        expect(c.memberLavender, c.lavender);
      });

      test('the letter on them is what it was', () {
        expect(c.onMemberCoral, c.onCoral);
        expect(c.onMemberLavender, c.text);
      });

      for (final theme in groupThemes) {
        test('no avatar ground moves when a group wears ${theme.name}', () {
          final worn = wornTheme(c, theme);
          expect(worn.plum, isNot(c.plum));
          expect(worn.coral, isNot(c.coral));
          expect(worn.lavender, isNot(c.lavender));
          for (final color in AvatarColor.values) {
            expect(color.ground(worn), color.ground(c), reason: color.name);
          }
        });

        test('the letter on plum, coral and lavender stays in '
            '${theme.name} too', () {
          final worn = wornTheme(c, theme);
          expect(worn.text, isNot(c.text));
          expect(worn.onCoral, isNot(c.onCoral));
          expect(AvatarColor.plum.ink(worn), c.onPlum);
          expect(AvatarColor.coral.ink(worn), c.onMemberCoral);
          expect(AvatarColor.lavender.ink(worn), c.onMemberLavender);
        });
      }
    });
  }

  test('the member colours are written out, never a pointer to a colour a '
      'theme changes', () {
    final tokens =
        jsonDecode(File('design/tokens.json').readAsStringSync())
            as Map<String, dynamic>;
    final colours = [
      for (final t
          in (tokens['color'] as Map<String, dynamic>)['tokens'] as List)
        t as Map<String, dynamic>,
    ];
    const fixed = [
      'member-plum',
      'member-coral',
      'on-member-coral',
      'member-lavender',
      'on-member-lavender',
    ];
    for (final name in fixed) {
      final token = colours.singleWhere((t) => t['name'] == name);
      final value = token['value'];
      final written = value is Map ? value.values : [value];
      for (final v in written) {
        expect(v, isNot(contains('{')), reason: '$name points at $v');
      }
    }
  });
}
