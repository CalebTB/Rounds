// The test kit for splitting what Rounds+ cost (plus-3 Part B): a page with
// the thank-you's offer, the pass page's row and the opened cost's menu on
// it, over the boards' world, and the tiles, amounts and buttons the tests
// reach.
import 'dart:async';

import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:rounds/core/widgets/widgets.dart';
import 'package:rounds/features/home/home_screen.dart';
import 'package:rounds/features/pass_split/pass_cost_menu.dart';
import 'package:rounds/features/pass_split/pass_share_field.dart';
import 'package:rounds/features/pass_split/pass_split_offer.dart';
import 'package:rounds/features/pass_split/pass_split_row.dart';
import 'package:rounds/features/pass_split/pass_split_screen.dart';
import 'package:rounds/features/pass_split/pass_split_tile.dart';

import '../../support/app_harness.dart';

/// The split screen.
Finder get passSplitScreen => find.byType(PassSplitScreen);

/// [label]'s button, the first of its faces.
Finder passButton(String label) => find.widgetWithText(AppButton, label).first;

/// The split screen's main button.
Finder get sendButton =>
    find.descendant(of: passSplitScreen, matching: find.byType(AppButton)).last;

/// What the main button says.
String sendLabel(WidgetTester tester) =>
    tester.widget<AppButton>(sendButton).label;

/// [name]'s tile on the split screen.
Finder passTile(String name) => find.widgetWithText(PassSplitTile, name).first;

/// What [name]'s tile says under it.
String tileShare(WidgetTester tester, String name) =>
    tester.widget<PassSplitTile>(passTile(name)).share;

/// The amount of [name] ("You" for the buyer) on the list.
Finder shareField(String name) => find.byWidgetPredicate(
  (widget) =>
      widget is PassShareField &&
      widget.label ==
          (name == strings.passSplitYou
              ? strings.passSplitYourShare
              : strings.passSplitShareOf(name)),
);

/// [name]'s amount on the list, in cents.
int shareCents(WidgetTester tester, String name) =>
    tester.widget<PassShareField>(shareField(name)).cents;

/// Types [text] as [name]'s amount, the keyboard staying up.
Future<void> typeShare(WidgetTester tester, String name, String text) async {
  final typing = find.descendant(
    of: shareField(name),
    matching: find.byType(EditableText),
  );
  await tester.ensureVisible(typing);
  await tester.pumpAndSettle();
  await tester.showKeyboard(typing);
  await tester.enterText(typing, text);
  await tester.pumpAndSettle();
}

/// Taps [finder] once it is in view, and lets it settle.
Future<void> tapInView(WidgetTester tester, Finder finder) async {
  await tester.ensureVisible(finder);
  await tester.pumpAndSettle();
  await tester.tap(finder);
  await tester.pumpAndSettle();
}

/// Pushes a page over Home, inside its tab, with [groupId]'s offer and row
/// on it, between two rows of their own as on the pass page, and, with
/// [expenseId], that cost's menu.
Future<void> openSpots(
  WidgetTester tester, {
  required String groupId,
  String? expenseId,
}) async {
  unawaited(
    Navigator.of(tester.element(find.byType(HomeScreen))).push(
      MaterialPageRoute<void>(
        builder: (_) => SpotsPage(groupId: groupId, expenseId: expenseId),
      ),
    ),
  );
  await tester.pumpAndSettle();
}

/// The page [openSpots] pushes.
class SpotsPage extends StatelessWidget {
  const SpotsPage({super.key, required this.groupId, this.expenseId});

  final String groupId;
  final String? expenseId;

  @override
  Widget build(BuildContext context) {
    final cost = expenseId;
    return AppScreen(
      topBar: AppTopBar.pushed(
        parentTitle: 'Back',
        onBack: () => Navigator.of(context).pop(),
        actions: [if (cost != null) PassCostMenu(expenseId: cost)],
      ),
      body: ListView(
        children: [
          PassSplitOffer(groupId: groupId),
          AppListGroup(
            children: [
              const AppListRow(title: 'Renews'),
              PassSplitRow(groupId: groupId),
              const AppListRow(title: 'Manage'),
            ],
          ),
        ],
      ),
    );
  }
}

/// Pushes a page over Home with [spot] alone on it, in a [SpotHolder] as
/// big as the spot.
Future<void> openSpot(WidgetTester tester, Widget spot) async {
  unawaited(
    Navigator.of(tester.element(find.byType(HomeScreen))).push(
      MaterialPageRoute<void>(
        builder: (_) => Material(
          child: Column(children: [SpotHolder(child: spot)]),
        ),
      ),
    ),
  );
  await tester.pumpAndSettle();
}

/// Holds one spot, taking the room it takes.
class SpotHolder extends StatelessWidget {
  const SpotHolder({super.key, required this.child});

  final Widget child;

  @override
  Widget build(BuildContext context) => child;
}
