// nudges-1 Part C, Builds 7 (V2NudgeDown): Group settings has Nudges under
// Mute this group, for the owner and a member alike, on while nudges come.
// Off turns them down for that group alone, at once; a change that didn't
// save goes back with a toast; a copy saved before nudges-1 reads as on.
// It holds on the smallest and the largest phone at the largest text.
import 'package:flutter_test/flutter_test.dart';
import 'package:rounds/core/navigation/app_routes.dart';
import 'package:rounds/core/navigation/group_landing.dart';
import 'package:rounds/core/widgets/widgets.dart';
import 'package:rounds/features/groups/group_summary_json.dart';
import 'package:rounds/features/manage/manage_leave_row.dart';
import 'package:rounds/features/manage/manage_mute_row.dart';
import 'package:rounds/features/manage/manage_nudges_row.dart';
import 'package:rounds/features/manage/manage_screen.dart';

import '../../support/app_harness.dart';
import '../../support/reachable.dart';
import '../../support/real_font.dart';
import '../your_groups/your_groups_test_kit.dart';

Finder onManage(Finder finder) =>
    find.descendant(of: find.byType(ManageScreen), matching: finder);

Finder nudgesSwitch() => onManage(
  find.descendant(
    of: find.byType(ManageNudgesRow),
    matching: find.byType(AppSwitch),
  ),
);

bool nudgesOn(WidgetTester tester) =>
    tester.widget<AppSwitch>(nudgesSwitch()).value;

double topOf(WidgetTester tester, Type type) =>
    tester.getTopLeft(onManage(find.byType(type))).dy;

void main() {
  testWidgets('the owner has it under Mute this group, on, with the '
      'board\'s words', (tester) async {
    final world = TwoGroups();
    await world.pump(tester);
    await goTo(tester, AppRoutes.groupSettingsOn(AppRoutes.home));

    expect(onManage(find.text('Nudges')), findsOneWidget);
    expect(
      onManage(
        find.text(
          'Asks to answer, pay or bring something. Event reminders still '
          'come.',
        ),
      ),
      findsOneWidget,
    );
    expect(nudgesOn(tester), isTrue);
    expect(
      topOf(tester, ManageNudgesRow),
      greaterThan(topOf(tester, ManageMuteRow)),
    );
  });

  testWidgets('a member has it between Mute this group and Leave group, and '
      'turning it off saves at once for that group alone', (tester) async {
    final world = TwoGroups();
    await world.pump(tester);
    selectGroup(containerOf(tester).read, world.climbers);
    await tester.pumpAndSettle();
    await goTo(tester, AppRoutes.groupSettingsOn(AppRoutes.home));

    expect(
      topOf(tester, ManageNudgesRow),
      greaterThan(topOf(tester, ManageMuteRow)),
    );
    expect(
      topOf(tester, ManageNudgesRow),
      lessThan(topOf(tester, ManageLeaveRow)),
    );
    await tapAndSettle(tester, nudgesSwitch());

    expect(world.groups.nudgesOffSent.last, (
      groupId: world.climbers,
      off: true,
    ));
    expect(nudgesOn(tester), isFalse);
    expect(world.groups.nudgesOff[sam.id], {world.climbers});
    expect(world.groups.muted[sam.id], isNull, reason: 'Mute is its own');

    await tapAndSettle(tester, nudgesSwitch());
    expect(world.groups.nudgesOffSent.last, (
      groupId: world.climbers,
      off: false,
    ));
    expect(nudgesOn(tester), isTrue);
  });

  testWidgets('turned down already, it reads off', (tester) async {
    final world = TwoGroups();
    world.groups.nudgesOff[sam.id] = {world.usuals};
    await world.pump(tester);
    await goTo(tester, AppRoutes.groupSettingsOn(AppRoutes.home));
    expect(nudgesOn(tester), isFalse);
  });

  testWidgets('not saved: the switch goes back and a toast says so, and '
      'Retry saves it', (tester) async {
    final world = TwoGroups();
    await world.pump(tester);
    await goTo(tester, AppRoutes.groupSettingsOn(AppRoutes.home));
    world.groups.nudgesOffFailure = Exception('offline');

    await tapAndSettle(tester, nudgesSwitch());

    expect(nudgesOn(tester), isTrue);
    expect(find.text(strings.manageNudgesFailed), findsOneWidget);

    world.groups.nudgesOffFailure = null;
    await tester.tap(find.text(strings.toastRetry));
    await tester.pumpAndSettle();
    expect(nudgesOn(tester), isFalse);
    expect(world.groups.nudgesOff[sam.id], {world.usuals});
  });

  test('a group saved on the phone before nudges-1 reads as nudges on', () {
    final saved = GroupSummaryJson.toJson(
      GroupSummaryJson.fromJson({
        'group_id': 'g',
        'name': 'The Usuals',
        'role': 'member',
        'muted': false,
        'joined_at': '2026-11-01T00:00:00.000Z',
        'member_count': 3,
        'owner_name': 'Jordan',
        'waiting_count': 0,
      }),
    );
    expect(saved['nudges_off'], isFalse);
    expect(
      GroupSummaryJson.fromJson({...saved, 'nudges_off': true}).nudgesOff,
      isTrue,
    );
  });

  group('V2NudgeDown sizes', () {
    setUpAll(loadRoboto);

    for (final phone in [smallestPhone, largestPhone]) {
      testWidgets('nothing is clipped on the ${phone.name} at the largest '
          'text', (tester) async {
        final world = TwoGroups();
        await world.pump(tester, phone: phone, textScale: largestTextScale);
        await goTo(tester, AppRoutes.groupSettingsOn(AppRoutes.home));
        expect(tester.takeException(), isNull);

        for (final words in [
          strings.manageNudgesTitle,
          strings.manageNudgesDetail,
        ]) {
          await expectReachable(tester, onManage(find.text(words)));
        }
        await expectReachable(tester, nudgesSwitch(), whole: true);
        expectNoBrokenWords(tester);
        expect(tester.takeException(), isNull);
      });
    }
  });
}
