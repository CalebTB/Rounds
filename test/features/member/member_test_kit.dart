import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';
import 'package:rounds/core/auth/stand_in/test_people.dart';
import 'package:rounds/core/navigation/app_routes.dart';
import 'package:rounds/core/theme/theme.dart';
import 'package:rounds/core/widgets/sheet/app_sheet_panel.dart';
import 'package:rounds/core/widgets/widgets.dart';
import 'package:rounds/features/member/member_screen.dart';

/// The test people the member tests use. Sam owns "The Usuals". Their
/// birthdays are `fakePeople`'s: Sam Jan 10, Jordan Feb 11, Alex Mar 12.
final sam = testPeople[0];
final jordan = testPeople[1];
final alex = testPeople[2];

/// Opens [personId]'s profile from wherever the app is, inside the Crew
/// tab, as tapping their row will.
Future<void> openMember(
  WidgetTester tester,
  String personId, {
  bool settle = true,
}) async {
  GoRouter.of(
    tester.element(find.byType(AppTabBar)),
  ).go(AppRoutes.crewMember(personId));
  if (settle) {
    await tester.pumpAndSettle();
  } else {
    await tester.pump();
  }
}

/// [finder] on the profile only.
Finder onMember(Finder finder) =>
    find.descendant(of: find.byType(MemberScreen), matching: finder);

/// The top bar's More.
Finder get moreButton => onMember(find.byType(AppIconButton));

/// The sheet that is up.
Finder get sheet => find.byType(AppSheetPanel);

/// [text] in the sheet.
Finder inSheet(String text) =>
    find.descendant(of: sheet, matching: find.text(text));

/// The button labelled [label] in [of]. A button that can load lays out
/// both its faces, so its words are found twice: this is the one button.
Finder buttonIn(Finder of, String label) => find
    .descendant(of: of, matching: find.widgetWithText(AppButton, label))
    .first;

/// Opens More.
Future<void> openMenu(WidgetTester tester) async {
  await tester.tap(moreButton);
  await tester.pumpAndSettle();
  expect(sheet, findsOneWidget);
}

/// Opens More, then [action]'s row, and lets its confirmation come up.
Future<void> chooseFromMenu(WidgetTester tester, String action) async {
  await openMenu(tester);
  // At the largest text on a small phone the sheet scrolls.
  await tester.ensureVisible(inSheet(action));
  await tester.pumpAndSettle();
  await tester.tap(inSheet(action));
  await tester.pumpAndSettle();
}

/// Taps [label] in the confirmation sheet and lets it go.
Future<void> confirm(WidgetTester tester, String label) async {
  await tester.tap(buttonIn(sheet, label));
  await tester.pumpAndSettle();
}

/// Waits for [message]'s toast to have come in, checks it is there, then
/// lets everything settle: a confirm toast goes again by itself.
Future<void> seeToast(WidgetTester tester, String message) async {
  await tester.pump();
  await tester.pump(AppDurations.durationBase);
  await tester.pump(AppDurations.durationBase);
  expect(find.text(message), findsOneWidget);
  await tester.pumpAndSettle();
}
