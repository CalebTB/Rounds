import 'dart:async';

import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';
import 'package:rounds/core/auth/stand_in/test_people.dart';
import 'package:rounds/core/clock/clock.dart';
import 'package:rounds/core/navigation/app_routes.dart';
import 'package:rounds/core/widgets/widgets.dart';
import 'package:rounds/features/crew/crew_group.dart';
import 'package:rounds/features/crew/crew_screen.dart';
import 'package:rounds/features/crew/group_invite.dart';

import '../../support/app_harness.dart';
import '../../support/fake_crew_repository.dart';

/// A crew whose group read and invite can each be held on their own, so a
/// screen can be caught loading while the setup gate's look-up goes
/// through.
class HeldCrew extends FakeCrewRepository {
  HeldCrew({required super.caller, super.people, super.clock});

  /// All seven test people in "The Usuals", Sam its owner.
  factory HeldCrew.usuals({required String? Function() caller, Clock? clock}) {
    final crew = HeldCrew(caller: caller, clock: clock);
    crew.addGroup(
      name: 'The Usuals',
      members: [for (final person in testPeople) person.id],
    );
    return crew;
  }

  Completer<void>? groupHold;
  Completer<void>? inviteHold;

  @override
  Future<CrewGroup> group(String groupId) async {
    await groupHold?.future;
    return super.group(groupId);
  }

  @override
  Future<GroupInvite> invite(String groupId) async {
    await inviteHold?.future;
    return super.invite(groupId);
  }
}

/// Pumps until the tabs are up, for an app pumped without settling.
Future<void> pumpToTabs(WidgetTester tester) async {
  for (var i = 0; i < 20 && find.byType(AppTabBar).evaluate().isEmpty; i++) {
    await tester.pump(const Duration(milliseconds: 50));
  }
  expect(find.byType(AppTabBar), findsOneWidget);
}

/// Opens the Crew tab and lets it settle.
Future<void> openCrew(WidgetTester tester) async {
  await tester.tap(tabBarLabel(strings.tabCrew));
  await tester.pumpAndSettle();
  expect(find.byType(CrewScreen).hitTestable(), findsOneWidget);
}

/// Opens Invite to group from wherever the app is, as Home's buttons do.
Future<void> openInvite(WidgetTester tester, {bool settle = true}) async {
  GoRouter.of(tester.element(find.byType(AppTabBar))).go(AppRoutes.crewInvite);
  if (settle) {
    await tester.pumpAndSettle();
  } else {
    await tester.pump();
  }
}

/// The button labelled [label] on the screen [on]. A button lays out its
/// idle and working faces together, so its words, and the button through
/// them, are found twice: this is the one button.
Finder button(String label, {Type on = CrewScreen}) => find
    .descendant(
      of: find.byType(on),
      matching: find.widgetWithText(AppButton, label),
    )
    .first;

/// [finder] on the Crew tab only, not on the tabs stacked behind it.
Finder onCrew(Finder finder) =>
    find.descendant(of: find.byType(CrewScreen), matching: finder);

/// Whether [finder] is shown: every `Visibility` above it is visible, as
/// a skeleton's quiet start makes it once the wait passes.
bool shown(WidgetTester tester, Finder finder) => tester
    .widgetList<Visibility>(
      find.ancestor(of: finder.first, matching: find.byType(Visibility)),
    )
    .every((visibility) => visibility.visible);

/// The row titles of the member list, top to bottom.
List<String> rowTitles(WidgetTester tester) => [
  for (final row in tester.widgetList<AppListRow>(
    onCrew(find.byType(AppListRow)),
  ))
    row.title,
];

/// The row for [title].
Finder rowFor(String title) => onCrew(find.widgetWithText(AppListRow, title));

/// Pulls the Crew list down far enough to refresh, from the middle of its
/// scroll view, which takes the drag wherever it lands.
Future<void> pullDown(WidgetTester tester) async {
  await tester.fling(
    onCrew(find.byType(CustomScrollView)),
    const Offset(0, 500),
    1000,
  );
  await tester.pump();
}

/// What reached the phone's clipboard.
class PhoneClipboard {
  PhoneClipboard(WidgetTester tester) {
    tester.binding.defaultBinaryMessenger.setMockMethodCallHandler(
      SystemChannels.platform,
      (call) async {
        if (call.method == 'Clipboard.setData') {
          copied.add((call.arguments as Map)['text'] as String);
        }
        return null;
      },
    );
    addTearDown(
      () => tester.binding.defaultBinaryMessenger.setMockMethodCallHandler(
        SystemChannels.platform,
        null,
      ),
    );
  }

  final copied = <String>[];
}
