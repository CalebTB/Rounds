import 'package:flutter/rendering.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';
import 'package:rounds/core/auth/stand_in/test_people.dart';
import 'package:rounds/core/navigation/app_routes.dart';
import 'package:rounds/core/theme/theme.dart';
import 'package:rounds/core/widgets/sheet/app_sheet_panel.dart';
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

/// A member's Leave group row.
Finder leaveRow() => onManage(find.byType(ManageLeaveRow));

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

/// A sheet's header words: the panel less its `space-6` sides, the close
/// button's target and its gap.
double sheetRoom(Phone phone) =>
    phone.size.width -
    AppSpacing.space6 * 2 -
    AppSizes.tapMin -
    AppSpacing.space3;

/// [title] when it holds a word wider than all the room a sheet's title
/// has on [phone]: the one paragraph of a sheet that may break.
Set<String> sheetTitleWider(WidgetTester tester, Phone phone, String title) =>
    widerThanTheirBox(tester, {
      find.descendant(
        of: find.byType(AppSheetPanel),
        matching: find.text(title),
      ): sheetRoom(
        phone,
      ),
    });

/// The words among [rooms]' that hold a word wider than all the room they
/// could ever have at this phone's size: the only words that may break.
Set<String> widerThanTheirBox(WidgetTester tester, Map<Finder, double> rooms) {
  final wider = <String>{};
  for (final entry in rooms.entries) {
    for (final paragraph in tester.renderObjectList<RenderParagraph>(
      find.descendant(
        of: entry.key,
        matching: find.byType(RichText),
        matchRoot: true,
      ),
    )) {
      if (paragraph.getMinIntrinsicWidth(double.infinity) > entry.value) {
        wider.add(paragraph.text.toPlainText());
      }
    }
  }
  return wider;
}

/// The words of a list row that goes somewhere: the screen less its
/// `space-4` margins, the group's 1 pt outline each side, the row's
/// `space-4` padding, and the chevron with its gap.
double chevronRowRoom(Phone phone) =>
    phone.size.width -
    AppSpacing.space4 * 2 -
    1 * 2 -
    AppSpacing.space4 * 2 -
    AppSizes.iconSm -
    AppSpacing.space3;
