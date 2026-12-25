import 'dart:io';

import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';

/// Loads Roboto, Android's own system font, so text in a test is measured
/// at real widths.
///
/// The app's text styles name no family, so on Android they draw in
/// Roboto. Without this, tests draw every letter as a square as wide as the
/// font size, which is about twice Roboto's width: words that fit on a
/// phone look cut short in the test. Roboto ships in the Flutter SDK's
/// cache (`bin/cache/artifacts/material_fonts/`), locally and in CI.
Future<void> loadRoboto() => _loadRobotoAs('Roboto');

/// Loads Roboto in place of iPhone's own font, for tests that run as
/// iPhone (`TargetPlatform.iOS`).
///
/// There the theme's text takes the iOS family names, `CupertinoSystemText`
/// and `CupertinoSystemDisplay`, which the phone draws in SF. SF isn't in
/// the Flutter SDK, so without this every letter is drawn as a square.
/// Roboto stands in under those names: it is about SF's width, so words
/// that fit on an iPhone fit in the test.
Future<void> loadRobotoAsIphoneFont() async {
  await _loadRobotoAs('CupertinoSystemText');
  await _loadRobotoAs('CupertinoSystemDisplay');
}

Future<void> _loadRobotoAs(String family) async {
  final root = Platform.environment['FLUTTER_ROOT'];
  if (root == null) {
    fail('FLUTTER_ROOT is not set; run with `flutter test`.');
  }
  final dir = '$root/bin/cache/artifacts/material_fonts';
  final loader = FontLoader(family);
  // Regular for 400, Medium nearest 600, Bold for 700.
  for (final face in ['Regular', 'Medium', 'Bold']) {
    final file = File('$dir/Roboto-$face.ttf');
    if (!file.existsSync()) fail('Roboto is missing from ${file.path}.');
    final bytes = file.readAsBytesSync();
    loader.addFont(Future.value(ByteData.view(bytes.buffer)));
  }
  await loader.load();
}

/// Loads the app's own display font, Bricolage Grotesque, from the font
/// file the app bundles (`design/system/fonts/`): the wordmark and the
/// birthday greeting are drawn in it. Tests don't load the app's fonts by
/// themselves, so without this those words are drawn in squares.
Future<void> loadDisplayFont() async {
  final file = File('design/system/fonts/BricolageGrotesque-Variable.ttf');
  if (!file.existsSync()) fail('The display font is missing at ${file.path}.');
  final loader = FontLoader('Bricolage Grotesque')
    ..addFont(Future.value(ByteData.view(file.readAsBytesSync().buffer)));
  await loader.load();
}
