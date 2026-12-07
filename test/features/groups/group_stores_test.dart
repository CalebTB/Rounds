// What the phone keeps of a person's groups (Sprint 16): the last list
// for the selector offline, and the last selected group, per person.
import 'package:flutter_test/flutter_test.dart';
import 'package:rounds/core/clock/calendar_day.dart';
import 'package:rounds/features/crew/crew_group.dart';
import 'package:rounds/features/groups/group_summary.dart';
import 'package:rounds/features/groups/group_summary_json.dart';
import 'package:rounds/features/groups/shared_preferences_last_group_store.dart';
import 'package:rounds/features/groups/shared_preferences_saved_groups_store.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../../support/group_rows.dart';

void main() {
  setUp(() => SharedPreferences.setMockInitialValues({}));

  test('a my_groups() row reads every column', () {
    final row = GroupSummaryJson.fromJson({
      'group_id': 'g1',
      'name': 'The Usuals',
      'photo_path': 'g1/photo.jpg',
      'role': 'owner',
      'muted': true,
      'joined_at': '2026-11-01T18:00:00Z',
      'member_count': 7,
      'owner_name': 'Sam',
      'next_event_id': 'e1',
      'next_event_title': 'Friendsgiving',
      'next_event_starts_at': null,
      'next_event_starts_on': '2026-11-27',
      'waiting_count': 2,
    });
    expect(
      row,
      GroupSummary(
        groupId: 'g1',
        name: 'The Usuals',
        photoPath: 'g1/photo.jpg',
        role: CrewRole.owner,
        muted: true,
        joinedAt: DateTime.utc(2026, 11, 1, 18),
        memberCount: 7,
        ownerName: 'Sam',
        nextEventId: 'e1',
        nextEventTitle: 'Friendsgiving',
        nextEventStartsOn: CalendarDay(2026, 11, 27),
        waitingCount: 2,
      ),
    );
    expect(GroupSummaryJson.fromJson(GroupSummaryJson.toJson(row)), row);
  });

  test('the saved list reads back for its person only', () async {
    const store = SharedPreferencesSavedGroupsStore();
    final groups = [groupRow('g1'), groupRow('g2', muted: true)];
    await store.write('p1', groups);
    expect(await store.read('p1'), groups);
    expect(await store.read('p2'), isNull);
    expect(SharedPreferencesSavedGroupsStore.keyFor('p1'), 'my_groups:p1');
    await store.clear('p1');
    expect(await store.read('p1'), isNull);
  });

  test('a broken saved list reads as none', () async {
    SharedPreferences.setMockInitialValues({
      SharedPreferencesSavedGroupsStore.keyFor('p1'): '[{"group_id": 1}]',
    });
    expect(await const SharedPreferencesSavedGroupsStore().read('p1'), isNull);
  });

  test('the last group is kept per person', () async {
    const store = SharedPreferencesLastGroupStore();
    await store.write('p1', 'g2');
    await store.write('p2', 'g1');
    expect(await store.read('p1'), 'g2');
    expect(await store.read('p2'), 'g1');
    expect(SharedPreferencesLastGroupStore.keyFor('p1'), 'last_group:p1');
    await store.clear('p1');
    expect(await store.read('p1'), isNull);
  });
}
