// Delete group (Caleb, Dec 10): the owner's last setting. It asks first,
// as Leave group does, then deletes the group for everyone and goes on as
// after a leave. While anything in the group is still owed on it is turned
// off with "Settle up first.", and a delete the server refuses for that
// says so. A member never sees it.
import 'package:flutter_test/flutter_test.dart';
import 'package:rounds/core/auth/stand_in/test_people.dart';
import 'package:rounds/core/navigation/app_routes.dart';
import 'package:rounds/core/widgets/widgets.dart';
import 'package:rounds/features/crew/crew_failure.dart';
import 'package:rounds/features/manage/manage_leave_row.dart';
import 'package:rounds/features/manage/manage_off_row.dart';
import 'package:rounds/features/manage/manage_screen.dart';

import '../../support/app_harness.dart';
import '../../support/fake_auth.dart';
import '../../support/fake_crew_repository.dart';
import '../../support/fake_photos.dart';
import '../../support/router_path.dart';
import 'manage_test_kit.dart';

/// The owner's Delete group row, when it can be used.
Finder deleteRow() =>
    onManage(find.widgetWithText(ManageLeaveRow, strings.manageDelete));

/// The owner's Delete group row, turned off.
Finder deleteOffRow() =>
    onManage(find.widgetWithText(ManageOffRow, strings.manageDelete));

void main() {
  late FakeAuth auth;
  late FakeCrewRepository crew;
  late FakeGroupPhotoStore photos;

  Future<void> openAs(
    WidgetTester tester,
    TestPerson person, {
    bool owed = false,
    String? photoPath,
  }) async {
    auth = FakeAuth.signedInAs(person);
    crew = FakeCrewRepository.allInOneGroup(caller: () => auth.current?.id);
    if (owed) crew.owed.add('group-1');
    if (photoPath != null) crew.setPhotoElsewhere('group-1', photoPath);
    photos = FakeGroupPhotoStore();
    await pumpApp(tester, auth: auth, crew: crew, groupPhotos: photos);
    await openManage(tester);
  }

  testWidgets('the owner has Delete group in danger, with the trash icon', (
    tester,
  ) async {
    await openAs(tester, sam);

    expect(deleteRow(), findsOneWidget);
    expect(deleteOffRow(), findsNothing);
    expect(tester.widget<ManageLeaveRow>(deleteRow()).icon, AppIcons.trash);
  });

  testWidgets('a member doesn\'t see it', (tester) async {
    await openAs(tester, jordan);

    expect(find.text(strings.manageDelete), findsNothing);
  });

  testWidgets('asks first, naming the group, with Delete group in danger '
      'over Cancel; Cancel deletes nothing', (tester) async {
    await openAs(tester, sam);
    await tapAndSettle(tester, deleteRow());

    expect(find.text(strings.manageDeleteTitle('The Usuals')), findsOneWidget);
    expect(find.text(strings.manageDeleteMessage), findsOneWidget);
    expect(
      tester.widget<AppButton>(sheetButton(strings.manageDelete)).tone,
      AppButtonTone.danger,
    );

    await tapAndSettle(tester, sheetButton(strings.topBarCancel));
    expect(crew.deleted, isEmpty);
    expect(find.byType(ManageScreen), findsOneWidget);
  });

  testWidgets('Delete group deletes it for everyone and goes on to '
      'Join or start a group', (tester) async {
    await openAs(tester, sam);
    await tapAndSettle(tester, deleteRow());
    await tapAndSettle(tester, sheetButton(strings.manageDelete));

    expect(crew.deleted, ['group-1']);
    for (final person in testPeople) {
      expect(crew.groupOf(person.id), isNull, reason: person.firstName);
    }
    expect(routerPath(tester), AppRoutes.join);
  });

  testWidgets('in another group too: on to it, in the tabs', (tester) async {
    auth = FakeAuth.signedInAs(sam);
    crew = FakeCrewRepository.allInOneGroup(caller: () => auth.current?.id);
    final book = crew.addGroup(name: 'Book Club', members: [sam.id, alex.id]);
    await pumpApp(tester, auth: auth, crew: crew);
    await openManage(tester);
    await tapAndSettle(tester, deleteRow());
    await tapAndSettle(tester, sheetButton(strings.manageDelete));

    expect(crew.groupsOf(sam.id), [book]);
    expect(find.byType(ManageScreen), findsNothing);
    expect(find.byType(AppTabBar), findsOneWidget);
  });

  testWidgets('its photo is deleted once the group is gone', (tester) async {
    await openAs(tester, sam, photoPath: 'group-1/photo.jpg');
    await tapAndSettle(tester, deleteRow());
    await tapAndSettle(tester, sheetButton(strings.manageDelete));

    expect(photos.deleted, ['group-1/photo.jpg']);
  });

  testWidgets('while it is owed on: turned off with "Settle up first." and '
      'a tap does nothing', (tester) async {
    await openAs(tester, sam, owed: true);

    expect(deleteRow(), findsNothing);
    expect(deleteOffRow(), findsOneWidget);
    expect(onManage(find.text(strings.manageDeleteOwedDetail)), findsOneWidget);

    await tapAndSettle(tester, deleteOffRow());
    expect(find.text(strings.manageDeleteTitle('The Usuals')), findsNothing);
    expect(crew.deleted, isEmpty);
  });

  testWidgets('owed on since the page opened: the server refuses, a toast '
      'says to settle up first, and the row turns off', (tester) async {
    await openAs(tester, sam);
    crew.owed.add('group-1');
    await tapAndSettle(tester, deleteRow());
    await tapAndSettle(tester, sheetButton(strings.manageDelete));

    expect(crew.groupOf(sam.id), 'group-1');
    expect(find.text(strings.manageDeleteOwedDetail), findsWidgets);
    expect(deleteOffRow(), findsOneWidget);
    expect(routerPath(tester), AppRoutes.crewManage);
  });

  testWidgets('not sent: a toast says so, the group stays, and Retry '
      'deletes it', (tester) async {
    await openAs(tester, sam);
    crew.deleteFailure = const CrewFailure(CrewProblem.unreachable);
    await tapAndSettle(tester, deleteRow());
    await tapAndSettle(tester, sheetButton(strings.manageDelete));

    expect(find.text(strings.manageDeleteFailed('The Usuals')), findsOneWidget);
    expect(routerPath(tester), AppRoutes.crewManage);

    crew.deleteFailure = null;
    await tapAndSettle(tester, find.text(strings.toastRetry));
    expect(crew.groupOf(sam.id), isNull);
    expect(routerPath(tester), AppRoutes.join);
  });

  testWidgets('no longer the owner: a toast says so and the page becomes '
      'a member\'s, without Delete group', (tester) async {
    await openAs(tester, sam);
    crew.transferElsewhere('group-1', jordan.id);
    await tapAndSettle(tester, deleteRow());
    await tapAndSettle(tester, sheetButton(strings.manageDelete));

    expect(find.text(strings.manageNotOwner), findsOneWidget);
    expect(crew.groupOf(sam.id), 'group-1');
    expect(find.text(strings.manageDelete), findsNothing);
  });
}
