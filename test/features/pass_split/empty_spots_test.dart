// The four spots of the split (plus-3, Part B) take no room for someone who
// paid nothing for the group's Rounds+, so nothing around them moves.
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:rounds/core/theme/theme.dart';
import 'package:rounds/features/pass_split/pass_cost_menu.dart';
import 'package:rounds/features/pass_split/pass_split_asks_slot.dart';
import 'package:rounds/features/pass_split/pass_split_offer.dart';
import 'package:rounds/features/pass_split/pass_split_row.dart';

import '../../board_shots/board_world.dart';
import '../../support/fake_group_limits_repository.dart';
import 'pass_split_kit.dart';

void main() {
  for (final (name, spot) in <(String, Widget Function(String group))>[
    ('the offer', (group) => PassSplitOffer(groupId: group)),
    ('the row', (group) => PassSplitRow(groupId: group)),
    ('the menu', (_) => const PassCostMenu(expenseId: 'pass-cost-1')),
    (
      'Home\'s slot',
      (group) => PassSplitAsksSlot(
        groupId: group,
        padding: const EdgeInsets.only(top: AppSpacing.space6),
      ),
    ),
  ]) {
    testWidgets('$name takes no room for a member', (tester) async {
      // Jordan paid, and split it; Sam looks.
      final world = BoardWorld();
      world.groupLimits.limits = fakePlusGroupLimits;
      world.passSplits.charge(world.groupId, buyerId: jordan.id, renewal: true);
      if (name == 'the menu') {
        world.passSplits.splitElsewhere(world.groupId, {
          jordan.id: 1250,
          sam.id: 1249,
        });
      }
      await world.pump(tester);
      await openSpot(tester, spot(world.groupId));
      expect(tester.getSize(find.byType(SpotHolder)).height, 0);
    });
  }
}
