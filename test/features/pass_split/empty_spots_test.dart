// The four spots plus-3 Part B fills take no room until it does, so nothing
// around them moves.
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:rounds/core/theme/theme.dart';
import 'package:rounds/features/pass_split/pass_cost_menu.dart';
import 'package:rounds/features/pass_split/pass_split_asks_slot.dart';
import 'package:rounds/features/pass_split/pass_split_offer.dart';
import 'package:rounds/features/pass_split/pass_split_row.dart';

void main() {
  for (final spot in const [
    PassSplitOffer(groupId: 'g1'),
    PassSplitRow(groupId: 'g1'),
    PassCostMenu(expenseId: 'e1'),
    PassSplitAsksSlot(
      groupId: 'g1',
      padding: EdgeInsets.only(top: AppSpacing.space6),
    ),
  ]) {
    testWidgets('${spot.runtimeType} takes no room', (tester) async {
      await tester.pumpWidget(Center(child: spot));
      expect(tester.getSize(find.byWidget(spot)), Size.zero);
    });
  }
}
