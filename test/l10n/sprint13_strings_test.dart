// The invite words Sprint 13 changed from Sprint 1's approved lines:
// docs/sprints/sprint-13.md (decision 12) word for word.
import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:rounds/core/config/app_config.dart';

import '../support/app_harness.dart' show strings;

/// The strings file writes ’ where the sprint note writes '.
String plain(String words) => words.replaceAll('’', "'");

void main() {
  final note = File('docs/sprints/sprint-13.md').readAsStringSync();

  test('the invite note and the share and text messages, word for word', () {
    const link = 'https://roundsapp.net/join/K7Q2XM';
    final lines = <String, String>{
      'Anyone with the QR, the code or the link joins The Usuals.': strings
          .inviteNote('The Usuals'),
      'Join The Usuals on ${AppConfig.appName}: $link or type the code '
          'K7Q2XM.': strings.inviteShareMessage(
        'The Usuals',
        AppConfig.appName,
        link,
        'K7Q2XM',
      ),
      'Join The Usuals on ${AppConfig.appName}: $link': strings
          .crewInviteLinkTextMessage('The Usuals', AppConfig.appName, link),
    };
    for (final entry in lines.entries) {
      expect(plain(entry.value), entry.key);
      final inNote = entry.key
          .replaceAll(AppConfig.appName, 'Rounds')
          .replaceAll(link, '<link>');
      expect(note, contains(inNote), reason: 'the line decision 12 records');
    }
  });
}
