import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';
import 'package:rounds/core/auth/stand_in/test_people.dart';
import 'package:rounds/core/navigation/app_routes.dart';
import 'package:rounds/core/widgets/widgets.dart';
import 'package:rounds/features/manage/manage_leave_row.dart';
import 'package:rounds/features/manage/manage_screen.dart';

import '../../support/app_harness.dart';

final sam = testPeople[0];
final jordan = testPeople[1];
final alex = testPeople[2];

/// Opens Group settings inside the Crew tab, as the group card does.
Future<void> openManage(WidgetTester tester, {bool settle = true}) async {
  GoRouter.of(tester.element(find.byType(AppTabBar))).go(AppRoutes.crewManage);
  if (settle) {
    await tester.pumpAndSettle();
  } else {
    await tester.pump();
  }
}

/// [finder] on Group settings only, not on the Crew tab under it.
Finder onManage(Finder finder) =>
    find.descendant(of: find.byType(ManageScreen), matching: finder);

/// The row titled [title] on Group settings.
Finder manageRow(String title) =>
    onManage(find.widgetWithText(AppListRow, title));

/// A member's Leave group row. The owner's Delete group is laid out by the
/// same widget, with its own words.
Finder leaveRow() =>
    onManage(find.widgetWithText(ManageLeaveRow, strings.manageLeave));

/// The titles of Group settings' list rows, top to bottom.
List<String> manageRowTitles(WidgetTester tester) => [
  for (final row in tester.widgetList<AppListRow>(
    onManage(find.byType(AppListRow)),
  ))
    row.title,
];

/// [name]'s Remove button on the owner's Members list.
Finder removeButton(String name) => find.descendant(
  of: manageRow(name),
  matching: find.widgetWithText(AppButton, strings.manageRemove),
);

/// The sheet's button labelled [label]. A button lays out its idle and
/// working faces together, so its words are found twice: this is the one
/// button.
Finder sheetButton(String label) => find.widgetWithText(AppButton, label).first;

/// Taps [finder] and lets everything settle.
Future<void> tapAndSettle(WidgetTester tester, Finder finder) async {
  await tester.ensureVisible(finder);
  await tester.pumpAndSettle();
  await tester.tap(finder);
  await tester.pumpAndSettle();
}
