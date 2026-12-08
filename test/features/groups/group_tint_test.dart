// A group's letter tile takes one tint everywhere: its place among the
// person's groups, oldest joined first (Sprint 16).

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:rounds/core/widgets/widgets.dart';
import 'package:rounds/features/groups/group_summary.dart';
import 'package:rounds/features/groups/group_tint.dart';
import 'package:rounds/features/groups/my_groups.dart';

import '../../support/group_rows.dart';

class _Groups extends MyGroups {
  _Groups(this.rows);
  final List<GroupSummary> rows;
  @override
  Future<List<GroupSummary>> build() async => rows;
}

Future<GroupTileTint> _tintOf(WidgetTester tester, String? groupId) async {
  late GroupTileTint tint;
  await tester.pumpWidget(
    ProviderScope(
      overrides: [
        myGroupsProvider.overrideWith(
          () => _Groups([
            groupRow('a'),
            groupRow('b'),
            groupRow('c'),
            groupRow('d'),
            groupRow('e'),
          ]),
        ),
      ],
      child: Consumer(
        builder: (context, ref, _) {
          tint = groupTintOf(ref, groupId);
          return const SizedBox.shrink();
        },
      ),
    ),
  );
  await tester.pump();
  return tint;
}

void main() {
  test(
    'the tints come in the selector order: lavender, sunny, mint, coral',
    () {
      expect(
        [for (var i = 0; i < 5; i++) GroupTileTint.forIndex(i)],
        [
          GroupTileTint.lavender,
          GroupTileTint.sunny,
          GroupTileTint.mint,
          GroupTileTint.coral,
          GroupTileTint.lavender,
        ],
      );
    },
  );

  testWidgets('a group takes the tint of its place among your groups', (
    tester,
  ) async {
    expect(await _tintOf(tester, 'a'), GroupTileTint.lavender);
    expect(await _tintOf(tester, 'c'), GroupTileTint.mint);
    expect(await _tintOf(tester, 'd'), GroupTileTint.coral);
  });

  testWidgets('a group you are not in, or none, is lavender', (tester) async {
    expect(await _tintOf(tester, 'elsewhere'), GroupTileTint.lavender);
    expect(await _tintOf(tester, null), GroupTileTint.lavender);
  });
}
