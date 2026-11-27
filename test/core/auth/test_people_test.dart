import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:rounds/core/auth/stand_in/test_people.dart';

void main() {
  test('the Sign in as list matches the seven people in supabase/seed.sql', () {
    final seed = File('supabase/seed.sql').readAsStringSync();
    final rows = RegExp(r"\((\d+), '(\w+)'\)").allMatches(seed).toList();

    expect(rows, hasLength(7));
    expect(testPeople, hasLength(rows.length));
    for (var i = 0; i < rows.length; i++) {
      final n = int.parse(rows[i].group(1)!);
      final name = rows[i].group(2)!;
      final person = testPeople[i];
      expect(person.firstName, name);
      expect(person.email, '${name.toLowerCase()}@example.test');
      expect(
        person.id,
        '00000000-0000-4000-8000-${n.toString().padLeft(12, '0')}',
      );
    }
  });
}
