// What the phone marks in a found row: the start of each word that begins
// with a typed word, as the server matches (search-1 Part A).
import 'package:flutter/painting.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:rounds/features/search/search_marks.dart';

List<String> marked(String text, String query) => [
  for (final mark in searchMarks(text, query)) mark.textInside(text),
];

void main() {
  test('marks the typed start of a word, whatever its case', () {
    expect(marked('Pine Lake', 'lak'), ['Lak']);
    expect(marked('Best lake day yet', 'LAKE'), ['lake']);
    expect(searchMarks('Pine Lake', 'lak'), [
      const TextRange(start: 5, end: 8),
    ]);
  });

  test('marks only where a word starts', () {
    expect(marked('Flake at the lakeside', 'lake'), ['lake']);
    expect(marked('Snowflakes', 'lake'), isEmpty);
  });

  test('marks every typed word, each as far as the longest reaches', () {
    expect(marked('the tent is in the trunk', 'the t'), [
      'the',
      't',
      'the',
      't',
    ]);
    expect(marked('Lakeside', 'la lake'), ['Lake']);
  });

  test('reads words as the server does: letters and numbers', () {
    expect(searchWords('  Lake-day, 2026! '), ['lake', 'day', '2026']);
    expect(marked('Lake clean-up', 'up'), ['up']);
    expect(marked('Jordan’s place', 'jordan'), ['Jordan']);
    expect(marked('Café run', 'café'), ['Café']);
  });

  test('marks nothing for nothing typed', () {
    expect(searchMarks('Pine Lake', ''), isEmpty);
    expect(searchMarks('Pine Lake', ' ·- '), isEmpty);
  });

  test('counts letters and numbers only', () {
    expect(searchLetters(''), 0);
    expect(searchLetters(' l '), 1);
    expect(searchLetters('l-'), 1);
    expect(searchLetters('la'), 2);
    expect(searchLetters('a b'), 2);
  });
}
