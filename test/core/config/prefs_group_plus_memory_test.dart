// Whether a group had Rounds+, kept on the phone (limits-1, Decided 18):
// one person's at a time, and gone when they are forgotten.
import 'package:flutter_test/flutter_test.dart';
import 'package:rounds/core/config/prefs_group_plus_memory.dart';
import 'package:shared_preferences/shared_preferences.dart';

void main() {
  const memory = PrefsGroupPlusMemory();

  setUp(() => SharedPreferences.setMockInitialValues({'theme': 'light'}));

  test('a phone that was never told knows nothing', () async {
    expect(await memory.read(personId: 'sam', groupId: 'g1'), isNull);
  });

  test('it gives back the yes or the no it was told, group by group, and '
      'the latest wins', () async {
    await memory.remember(personId: 'sam', groupId: 'g1', hasPlus: true);
    await memory.remember(personId: 'sam', groupId: 'g2', hasPlus: false);

    expect(await memory.read(personId: 'sam', groupId: 'g1'), isTrue);
    expect(await memory.read(personId: 'sam', groupId: 'g2'), isFalse);
    expect(await memory.read(personId: 'sam', groupId: 'g3'), isNull);

    await memory.remember(personId: 'sam', groupId: 'g1', hasPlus: false);
    expect(await memory.read(personId: 'sam', groupId: 'g1'), isFalse);
  });

  test('nobody reads what was kept for someone else', () async {
    await memory.remember(personId: 'sam', groupId: 'g1', hasPlus: true);
    expect(await memory.read(personId: 'jordan', groupId: 'g1'), isNull);
  });

  test('forgetting a person takes everything kept for them, and nothing '
      'else on the phone', () async {
    await memory.remember(personId: 'sam', groupId: 'g1', hasPlus: true);
    await memory.remember(personId: 'sam', groupId: 'g2', hasPlus: true);

    await memory.forget('sam');

    expect(await memory.read(personId: 'sam', groupId: 'g1'), isNull);
    expect(await memory.read(personId: 'sam', groupId: 'g2'), isNull);
    final prefs = await SharedPreferences.getInstance();
    expect(prefs.getKeys(), {'theme'});
  });

  test('keeping an answer for the next person drops what was kept for the '
      'one before', () async {
    await memory.remember(personId: 'sam', groupId: 'g1', hasPlus: true);
    await memory.remember(personId: 'sam', groupId: 'g2', hasPlus: true);

    await memory.remember(personId: 'jordan', groupId: 'g1', hasPlus: false);

    final prefs = await SharedPreferences.getInstance();
    expect(prefs.getKeys(), {
      'theme',
      PrefsGroupPlusMemory.keyFor('jordan', 'g1'),
    });
    expect(await memory.read(personId: 'sam', groupId: 'g1'), isNull);
    expect(await memory.read(personId: 'jordan', groupId: 'g1'), isFalse);
  });
}
