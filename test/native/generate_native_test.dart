// The words and tokens the native parts of a notification's answers use
// (act-1): made from the strings file and design/tokens.json, never by hand.
import 'dart:convert';
import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:rounds/core/config/app_config.dart';

import '../../tool/generate_native.dart' as native;

const swiftWords = '${native.swiftDir}/AnswerWords.swift';
const swiftTokens = '${native.swiftDir}/RoundsTokens.swift';
const kotlinWords = '${native.kotlinDir}/AnswerWords.kt';

void main() {
  final wordsJson = File(native.wordsPath).readAsStringSync();
  final tokensJson = File(native.tokensPath).readAsStringSync();
  final configDart = File(native.configPath).readAsStringSync();

  Map<String, String> generate({String? words, String? tokens}) =>
      native.generateNativeFiles(
        wordsJson: words ?? wordsJson,
        tokensJson: tokens ?? tokensJson,
        configDart: configDart,
      );

  /// The files made from the strings file with [changes] over it.
  Map<String, String> withWords(Map<String, String> changes) => generate(
    words: jsonEncode({
      ...jsonDecode(wordsJson) as Map<String, dynamic>,
      ...changes,
    }),
  );

  test('the committed Swift and Kotlin files match the strings file and '
      'design/tokens.json', () {
    final files = generate();
    expect(files.keys, {swiftWords, swiftTokens, kotlinWords});
    for (final entry in files.entries) {
      expect(
        File(entry.key).readAsStringSync(),
        entry.value,
        reason:
            '${entry.key} is out of date. '
            'Run: dart run tool/generate_native.dart',
      );
    }
  });

  test('nothing else is in the generated folders', () {
    final made = generate().keys.toSet();
    for (final dir in [native.swiftDir, native.kotlinDir]) {
      final files = Directory(dir).listSync(recursive: true).whereType<File>();
      expect(made, containsAll(files.map((f) => f.path)));
    }
  });

  test('a changed word changes on both phones', () {
    final files = withWords({'answerNoteFailedTitle': 'No luck'});
    expect(files[swiftWords], contains('static let failedTitle = "No luck"'));
    expect(files[kotlinWords], contains('const val failedTitle = "No luck"'));
  });

  test('a word for one phone stays off the other, under the same name', () {
    final files = generate();
    expect(
      files[swiftWords],
      contains('static let change = "Press another to change it."'),
    );
    expect(files[swiftWords], isNot(contains('Tap to change it')));
    expect(
      files[kotlinWords],
      contains('const val change = "Tap to change it."'),
    );
    expect(files[kotlinWords], isNot(contains('Press another')));
  });

  test('the top line shares the Notifications list\'s words', () {
    final swift = generate()[swiftWords]!;
    expect(
      swift,
      contains(
        '    static func hoursAgo(hours: Int) -> String {\n'
        '        hours == 1\n'
        '            ? "1 hour ago"\n'
        '            : "\\(hours) hours ago"\n'
        '    }\n',
      ),
    );
    expect(swift, contains('static let yesterday = "Yesterday"'));
  });

  test('the app\'s name comes from the app config', () {
    final files = generate();
    expect(
      files[swiftWords],
      contains('static let openApp = "Open ${AppConfig.appName}"'),
    );
    for (final text in files.values) {
      expect(text, isNot(contains('{appName}')));
    }
  });

  test('quotes, backslashes and dollar signs can\'t break out of a word', () {
    final files = withWords({'answerNoteGoingTitle': r'"$5" \ {title}'});
    expect(files[swiftWords], contains(r'"\"$5\" \\ \(title)"'));
    expect(files[kotlinWords], contains(r'"\"\$5\" \\ ${title}"'));
  });

  test('words the native parts couldn\'t fill are refused', () {
    for (final text in [
      '{count, plural, =0{none} other{some}}',
      '{time, select, day{today} other{later}}',
      '{title',
    ]) {
      expect(
        () => withWords({'answerNoteGoing': text}),
        throwsFormatException,
        reason: text,
      );
    }
  });

  test('a changed colour changes, and every colour that refers to it', () {
    final tokens = jsonDecode(tokensJson) as Map<String, dynamic>;
    final colours = (tokens['color'] as Map<String, dynamic>)['tokens'] as List;
    final plum = colours.firstWhere((t) => t['name'] == 'plum') as Map;
    plum['value'] = {'light': '#123456', 'dark': '#654321'};
    final swift = generate(tokens: jsonEncode(tokens))[swiftTokens];
    expect(
      swift,
      contains('static let plum = color(light: 0xFF123456, dark: 0xFF654321)'),
    );
    // text is {plum} in light, and its own colour in dark.
    expect(
      swift,
      contains('static let text = color(light: 0xFF123456, dark: '),
    );
  });

  test('what the boards draw with has a name', () {
    final swift = generate()[swiftTokens]!;
    // A see-through colour keeps its alpha.
    expect(
      swift,
      contains('scrim = color(light: 0x592A1745, dark: 0x8C000000)'),
    );
    expect(swift, contains('static let radiusMd: CGFloat = 16'));
    expect(swift, contains('static let space2: CGFloat = 8'));
    expect(swift, contains('static let durationFast: TimeInterval = 0.2'));
    expect(
      swift,
      contains(
        'static let calloutStrong = RoundsTextStyle(\n'
        '        size: 15, lineHeight: 20, weight: .semibold, letterSpacing: 0\n',
      ),
    );
    expect(
      swift,
      contains('first: CGPoint(x: 0.34, y: 1.56), second: CGPoint(x: 0.64, '),
    );
  });
}
