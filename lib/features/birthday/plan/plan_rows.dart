import 'package:material_ui/material_ui.dart';

import '../birthday_models.dart';
import '../chip_in/chip_in_row.dart';
import '../wishlist/wishlist_row.dart';
import 'group_card_row.dart';

/// One row on the birthday plan page, for [plan].
typedef BirthdayPlanRow =
    Widget Function(BuildContext context, BirthdayPlan plan);

/// The birthday plan page's rows, top to bottom (V2BdayPlan): the Group
/// card row (`bday-1`, Part B) and the Wishlist row (`bday-2`, Part B).
/// `bday-3` adds the gift chip-in's, one line, and the page draws whatever
/// is here, before and after the day.
final List<BirthdayPlanRow> birthdayPlanRows = [
  (context, plan) => GroupCardRow(plan: plan),
  (context, plan) => WishlistRow(plan: plan),
  (context, plan) => ChipInRow(plan: plan),
];
