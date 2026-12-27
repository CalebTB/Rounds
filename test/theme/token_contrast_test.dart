import 'dart:io';
import 'dart:math' as math;

import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:rounds/core/theme/theme.dart';

import 'worn_theme.dart';

/// Sprint 14's contrast check (Done when 3): every text and icon colour
/// against its ground, from the tokens, in both themes. Text needs 4.5 to
/// 1; icons and large titles 3 to 1 (WCAG 2.1, 1.4.3 and 1.4.11).
///
/// Since themes-1 (Done when 3) it runs for each theme a group can wear
/// too, Ocean, Forest, Sunset and Mono, light and dark: the same pairs,
/// and the ones a theme adds ([_themedPairs]). CI runs it with every
/// other test.
///
/// The pairs are the ones the boards draw: every piece of text and every
/// icon on the 118 dark boards, against the ground behind it (Dec 5).
/// Each pair is checked at its strictest use: a pair drawn as text
/// anywhere is held to 4.5 to 1 everywhere.
enum _Kind { text, icon, large }

typedef _Pair = (String ink, String ground, _Kind kind);

const List<_Pair> _pairs = [
  ('coralInk', 'bg', _Kind.text),
  ('coralInk', 'coralTint', _Kind.text),
  ('danger', 'bg', _Kind.text),
  ('danger', 'surface', _Kind.text),
  ('mintInk', 'mintTint', _Kind.text),
  ('mintInk', 'surface', _Kind.text),
  ('onCoral', 'coral', _Kind.text),
  ('onDanger', 'danger', _Kind.text),
  ('onMint', 'mint', _Kind.text),
  ('onPlum', 'plum', _Kind.text),
  ('onPlumMuted', 'plum', _Kind.text),
  ('onSunny', 'sunny', _Kind.text),
  // The ten member colours added on Dec 7 (Sprint 16), each with its ink.
  ('onSky', 'sky', _Kind.text),
  ('onRose', 'rose', _Kind.text),
  ('onLime', 'lime', _Kind.text),
  ('onPeach', 'peach', _Kind.text),
  ('onBerry', 'berry', _Kind.text),
  ('onOcean', 'ocean', _Kind.text),
  ('onPine', 'pine', _Kind.text),
  ('onCocoa', 'cocoa', _Kind.text),
  ('onSlate', 'slate', _Kind.text),
  ('onButter', 'butter', _Kind.text),
  // A rose face's initial on the limits boards names mint's ink
  // (DarkV2CrewChatKept, DarkV2Emoji*, DarkV2ReactMore*; limits-1). It is
  // the same colour as rose's own ink in both themes, and is held here
  // until the boards name `on-rose`.
  ('onMint', 'rose', _Kind.text),
  // The three that keep the original plum, coral and lavender whatever
  // theme a group wears (themes-1, Part A), each with its ink.
  ('onPlum', 'memberPlum', _Kind.text),
  ('onMemberCoral', 'memberCoral', _Kind.text),
  ('onMemberLavender', 'memberLavender', _Kind.text),
  // The Close button on the opened birthday card (V2BdayCardOpen).
  ('plum', 'onPlum', _Kind.icon),
  ('sunnyInk', 'sunnyTint', _Kind.text),
  ('surface', 'text', _Kind.text),
  ('text', 'bg', _Kind.text),
  ('text', 'coralTint', _Kind.large),
  ('text', 'fill', _Kind.text),
  ('text', 'lavender', _Kind.text),
  ('text', 'mintTint', _Kind.text),
  ('text', 'raised', _Kind.text),
  ('text', 'sunnyTint', _Kind.text),
  ('text', 'surface', _Kind.text),
  ('textMuted', 'bg', _Kind.text),
  ('textMuted', 'fill', _Kind.text),
  ('textMuted', 'mintTint', _Kind.text),
  ('textMuted', 'raised', _Kind.icon),
  ('textMuted', 'sunnyTint', _Kind.text),
  ('textMuted', 'surface', _Kind.text),
  ('textSubtle', 'bg', _Kind.text),
  ('textSubtle', 'fill', _Kind.text),
  ('textSubtle', 'surface', _Kind.text),
];

/// What a theme must hold on top (themes-1): the pairs the design
/// system's own check of the four themes held when Caleb approved them
/// (Dec 24, 2026) that the list above doesn't have.
const List<_Pair> _themedPairs = [
  // `plum` as a button or a picked control on the card and on the page.
  ('plum', 'surface', _Kind.icon),
  ('plum', 'bg', _Kind.icon),
  ('coralInk', 'surface', _Kind.text),
  ('textMuted', 'raised', _Kind.text),
  // The name on the opened birthday card, in `display`.
  ('accentOnPrimary', 'plum', _Kind.large),
];

/// The app's own dark look draws the name on the birthday card in coral on
/// its violet plum at 1.96 to 1, as it shipped in 1.6.0 (its goldens).
/// That is why a theme has `accent-on-primary`; the app's own dark value
/// is Caleb's to change, so the pair is held everywhere else.
const _shippedUnder = {('dark', 'accentOnPrimary', 'plum')};

/// The accent as a button always carries a word, so it only has to stand
/// out from the card as coral does in the app's own light look (the design
/// system's `themes.md`, Readability).
const _accentOnSurface = 2.8;

Color _token(AppColors c, String name) => switch (name) {
  'accentOnPrimary' => c.accentOnPrimary,
  'plum' => c.plum,
  'coral' => c.coral,
  'sunny' => c.sunny,
  'mint' => c.mint,
  'lavender' => c.lavender,
  'sky' => c.sky,
  'onSky' => c.onSky,
  'rose' => c.rose,
  'onRose' => c.onRose,
  'lime' => c.lime,
  'onLime' => c.onLime,
  'peach' => c.peach,
  'onPeach' => c.onPeach,
  'berry' => c.berry,
  'onBerry' => c.onBerry,
  'ocean' => c.ocean,
  'onOcean' => c.onOcean,
  'pine' => c.pine,
  'onPine' => c.onPine,
  'cocoa' => c.cocoa,
  'onCocoa' => c.onCocoa,
  'slate' => c.slate,
  'onSlate' => c.onSlate,
  'butter' => c.butter,
  'onButter' => c.onButter,
  'memberPlum' => c.memberPlum,
  'memberCoral' => c.memberCoral,
  'onMemberCoral' => c.onMemberCoral,
  'memberLavender' => c.memberLavender,
  'onMemberLavender' => c.onMemberLavender,
  'bg' => c.bg,
  'surface' => c.surface,
  'fill' => c.fill,
  'raised' => c.raised,
  'text' => c.text,
  'textMuted' => c.textMuted,
  'textSubtle' => c.textSubtle,
  'onPlum' => c.onPlum,
  'onPlumMuted' => c.onPlumMuted,
  'onCoral' => c.onCoral,
  'onSunny' => c.onSunny,
  'onMint' => c.onMint,
  'onDanger' => c.onDanger,
  'mintTint' => c.mintTint,
  'mintInk' => c.mintInk,
  'coralTint' => c.coralTint,
  'coralInk' => c.coralInk,
  'sunnyTint' => c.sunnyTint,
  'sunnyInk' => c.sunnyInk,
  'danger' => c.danger,
  _ => throw ArgumentError('No colour token named "$name"'),
};

/// WCAG's relative luminance of an opaque colour.
double _luminance(Color c) {
  double channel(double v) =>
      v <= 0.03928 ? v / 12.92 : math.pow((v + 0.055) / 1.055, 2.4).toDouble();
  return 0.2126 * channel(c.r) + 0.7152 * channel(c.g) + 0.0722 * channel(c.b);
}

double _ratio(Color a, Color b) {
  final la = _luminance(a);
  final lb = _luminance(b);
  return (math.max(la, lb) + 0.05) / (math.min(la, lb) + 0.05);
}

double _floor(_Kind kind) => kind == _Kind.text ? 4.5 : 3;

/// `deep-ink` becomes `deepInk`, as the generator names tokens.
String _camel(String token) {
  final parts = token.split('-');
  return parts.first +
      parts.skip(1).map((p) => p[0].toUpperCase() + p.substring(1)).join();
}

void main() {
  final themes = {
    'light': AppColors.light,
    'dark': AppColors.dark,
    for (final theme in groupThemes) ...{
      '${theme.name} light': GroupThemeColors.of(theme, Brightness.light),
      '${theme.name} dark': GroupThemeColors.of(theme, Brightness.dark),
    },
  };

  for (final MapEntry(key: theme, value: colours) in themes.entries) {
    group('in $theme', () {
      for (final (ink, ground, kind) in [..._pairs, ..._themedPairs]) {
        if (_shippedUnder.contains((theme, ink, ground))) continue;
        test('$ink on $ground reads (${kind.name})', () {
          final fg = _token(colours, ink);
          final bg = _token(colours, ground);
          expect(fg.a, 1, reason: '$ink must be opaque to be checked');
          expect(bg.a, 1, reason: '$ground must be opaque to be checked');
          final ratio = _ratio(fg, bg);
          expect(
            ratio,
            greaterThanOrEqualTo(_floor(kind)),
            reason:
                '$ink on $ground is ${ratio.toStringAsFixed(2)} to 1 in '
                '$theme, under ${_floor(kind)} to 1',
          );
        });
      }

      test('the accent stands out from the card', () {
        final ratio = _ratio(colours.coral, colours.surface);
        expect(
          ratio,
          greaterThanOrEqualTo(_accentOnSurface),
          reason:
              'coral on surface is ${ratio.toStringAsFixed(2)} to 1 in '
              '$theme, under $_accentOnSurface to 1',
        );
      });
    });
  }

  test('the one pair left out is still under, so the list stays honest', () {
    for (final (theme, ink, ground) in _shippedUnder) {
      final colours = themes[theme]!;
      expect(
        _ratio(_token(colours, ink), _token(colours, ground)),
        lessThan(3),
        reason: '$ink on $ground reads in $theme now: hold it with the rest',
      );
    }
  });

  test('every colour a board sets on its own ground is in the list', () {
    // An element that names both its colour and its background (a button,
    // a chip, a badge) is a pair this test must hold. Text on a card's or
    // screen's ground is inherited and listed by hand above.
    final listed = {for (final (ink, ground, _) in _pairs) '$ink on $ground'};
    final style = RegExp(r'style="([^"]*)"(>\s*<img\b)?');
    final colour = RegExp(r'(?:^|;)\s*color:\s*var\(--([\w-]+)\)');
    final ground = RegExp(
      r'(?:^|;)\s*background(?:-color)?:\s*var\(--([\w-]+)\)',
    );
    final missing = <String>{};
    final boards = Directory('design/screens/dark')
        .listSync()
        .whereType<File>()
        .where((f) => f.path.endsWith('.dc.html'))
        .where((f) => !f.path.endsWith('DarkPalette.dc.html'));
    for (final board in boards) {
      for (final m in style.allMatches(board.readAsStringSync())) {
        final s = m.group(1)!;
        // A photo's tile (photos-1): the picture covers the tile's ground,
        // and a mark over it sits on the photo's veil, not on the ground.
        if (m.group(2) != null) continue;
        final ink = colour.allMatches(s).lastOrNull?.group(1);
        final back = ground.allMatches(s).lastOrNull?.group(1);
        if (ink == null || back == null || ink == back) continue;
        // Decoration only: a coloured dot or bar carries no ink.
        if (const {'outline', 'border', 'scrim'}.contains(back)) continue;
        final pair = '${_camel(ink)} on ${_camel(back)}';
        if (!listed.contains(pair)) missing.add(pair);
      }
    }
    expect(missing, isEmpty, reason: 'Add these pairs to the list: $missing');
  });
}
