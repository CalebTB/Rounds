// A new chat finds a December screen the way /screen does: the sprint in
// docs/plan/sprint-plan.md, its heading in design/INDEX.md, the board file
// on that row, and the screen's name in docs/plan/screen-build-notes.md.
//
// scripts/check_refs.py already checks every file design/index.json lists
// exists, so this doesn't repeat it. It checks the rest of the way.
import 'dart:convert';
import 'dart:io';

import 'package:flutter_test/flutter_test.dart';

/// The sprints before the build goes to friends: Sprint 0 (motion only)
/// to Sprint 4, Nov 27 to Dec 14.
const decemberSprints = [0, 1, 2, 3, 4];

/// What stops a new chat finding a December board or its build notes, as
/// one line each. Empty when nothing does.
List<String> decemberGaps({
  required Map<String, dynamic> index,
  required String indexMd,
  required String plan,
  required String buildNotes,
  required bool Function(String path) exists,
}) {
  final gaps = <String>[];

  // design/INDEX.md: which files sit under which sprint heading.
  final headings = <int, String>{};
  final listedUnder = <String, int>{};
  int? sprint;
  for (final line in const LineSplitter().convert(indexMd)) {
    final heading = RegExp(r'^## Sprint (\d+) · (.+)$').firstMatch(line);
    if (heading != null) {
      sprint = int.parse(heading.group(1)!);
      headings[sprint] = heading.group(2)!.trim();
      continue;
    }
    if (line.startsWith('## ')) sprint = null;
    for (final path in RegExp(r'`(design/[^`]+)`').allMatches(line)) {
      final file = path.group(1)!;
      if (!exists(file)) gaps.add('design/INDEX.md names $file, not found');
      if (sprint != null && line.startsWith('|')) listedUnder[file] = sprint;
    }
  }

  // The plan names each sprint; INDEX.md must use the same name.
  final sprintNames = index['sprints'] as Map<String, dynamic>;
  for (final n in decemberSprints) {
    final planned = RegExp(
      '^### Sprint $n · (.+?) ·',
      multiLine: true,
    ).firstMatch(plan)?.group(1);
    if (planned == null) {
      gaps.add('docs/plan/sprint-plan.md has no Sprint $n heading');
    } else if (headings[n] != planned) {
      gaps.add(
        'design/INDEX.md: Sprint $n is "${headings[n]}", the plan says '
        '"$planned"',
      );
    } else if (sprintNames['$n'] != planned) {
      gaps.add(
        'design/index.json: Sprint $n is "${sprintNames['$n']}", the plan '
        'says "$planned"',
      );
    }
  }

  // Every December board sits under its own sprint in INDEX.md. A feature
  // built in pieces (Chat, from Dec 12, 2026) names its piece instead of a
  // sprint, so its boards are never December's.
  final boards = [
    for (final s in index['screens'] as List)
      if (s['sprint'] is int)
        (s['title'] as String, s['file'] as String, [s['sprint'] as int], true),
    for (final m in index['motion'] as List)
      if (m['sprints'] is List && (m['sprints'] as List).isNotEmpty)
        (
          'Motion ${m['number']} · ${m['title']}',
          m['file'] as String,
          [for (final n in m['sprints'] as List) n as int],
          false,
        ),
  ];
  final notes = buildNotes.toLowerCase();
  for (final (title, file, sprints, isScreen) in boards) {
    final first = sprints.reduce((a, b) => a < b ? a : b);
    if (!decemberSprints.contains(first)) continue;
    final under = listedUnder[file];
    if (under != first) {
      gaps.add(
        '$title ($file): design/INDEX.md lists it '
        '${under == null ? 'nowhere' : 'under Sprint $under'}, '
        'not under Sprint $first',
      );
    }
    // A screen's build notes are found by its name, before any " · State".
    final name = title.split(' · ').first;
    if (isScreen && !notes.contains(name.toLowerCase())) {
      gaps.add('$title: "$name" is not in docs/plan/screen-build-notes.md');
    }
  }
  return gaps;
}

void main() {
  final index =
      jsonDecode(File('design/index.json').readAsStringSync())
          as Map<String, dynamic>;
  final indexMd = File('design/INDEX.md').readAsStringSync();
  final plan = File('docs/plan/sprint-plan.md').readAsStringSync();
  final buildNotes = File('docs/plan/screen-build-notes.md').readAsStringSync();

  List<String> gaps({
    Map<String, dynamic>? index_,
    String? indexMd_,
    String? plan_,
    String? notes_,
    bool Function(String)? exists,
  }) => decemberGaps(
    index: index_ ?? index,
    indexMd: indexMd_ ?? indexMd,
    plan: plan_ ?? plan,
    buildNotes: notes_ ?? buildNotes,
    // A file or a folder, such as `design/screens/dark/`.
    exists:
        exists ??
        (path) =>
            FileSystemEntity.typeSync(path) != FileSystemEntityType.notFound,
  );

  test('every December screen and motion can be found from the repo: its '
      'sprint, its board and its build notes', () {
    expect(gaps(), isEmpty);
  });

  test('there are December boards to find', () {
    final screens = [
      for (final s in index['screens'] as List)
        if (decemberSprints.contains(s['sprint'])) s,
    ];
    expect(screens, isNotEmpty);
  });

  group('the check finds each way a board gets lost', () {
    // The first Sprint 1 screen, and the heading of another sprint, read
    // from the index so a renamed board doesn't break these.
    final screen =
        (index['screens'] as List).firstWhere((s) => s['sprint'] == 1)
            as Map<String, dynamic>;
    final board = screen['file'] as String;
    final name = (screen['title'] as String).split(' · ').first;
    final sprints = index['sprints'] as Map<String, dynamic>;
    final sprint2 = '## Sprint 2 · ${sprints['2']}';
    final sprint3 = '## Sprint 3 · ${sprints['3']}';

    test('a December row missing from INDEX.md', () {
      final lines = indexMd.split('\n')..removeWhere((l) => l.contains(board));
      expect(gaps(indexMd_: lines.join('\n')), [contains('nowhere')]);
    });

    test('a row under the wrong sprint', () {
      final lines = indexMd.split('\n');
      final moved = lines.removeAt(lines.indexWhere((l) => l.contains(board)));
      lines.insert(lines.indexOf(sprint2) + 1, moved);
      expect(gaps(indexMd_: lines.join('\n')), [contains('under Sprint 2')]);
    });

    test('a board INDEX.md names that is not in the repo', () {
      expect(gaps(exists: (path) => path != board), [
        contains('$board, not found'),
      ]);
    });

    test('a screen with no build notes', () {
      final notes = buildNotes.replaceAll(
        RegExp(RegExp.escape(name), caseSensitive: false),
        'zzz',
      );
      expect(gaps(notes_: notes), isNotEmpty);
      expect(gaps(notes_: notes), everyElement(contains('"$name"')));
    });

    test('a sprint named differently in INDEX.md and the plan', () {
      final renamed = indexMd.replaceFirst(sprint3, '## Sprint 3 · Renamed');
      expect(gaps(indexMd_: renamed), [contains('Sprint 3 is "Renamed"')]);
    });
  });
}
