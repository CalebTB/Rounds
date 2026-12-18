import 'package:material_ui/material_ui.dart';

import '../birthday_models.dart';
import '../chip_in/chip_in_row.dart';
import 'group_card_row.dart';

/// One row on the birthday plan page, for [plan].
typedef BirthdayPlanRow =
    Widget Function(BuildContext context, BirthdayPlan plan);

/// The birthday plan page's rows, top to bottom (V2BdayPlan): the Group
/// card row (`bday-1`, Part B). `bday-2` adds the wishlist's row and
/// `bday-3` the gift chip-in's, one line each, and the page draws whatever
/// is here, before and after the day.
final List<BirthdayPlanRow> birthdayPlanRows = [
  (context, plan) => GroupCardRow(plan: plan),
  (context, plan) => ChipInRow(plan: plan),
];
