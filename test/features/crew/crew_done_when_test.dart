// Sprint 8's "Done when" list, walked through the real screens on fakes with
// friends on phones of their own (test/support/friend_phones.dart), one fake
// server, the clock at noon on Saturday, Nov 28 in Central, every person's
// phone on Central.
//
// Each line, and where it is checked:
//
//   1. "An owner can't leave until ownership is transferred, and is a member
//      afterwards." The first test: Sam's Leave is turned off, the server
//      refuses it, he transfers to Jordan on his own phone, and is a member
//      on his phone and Jordan's; then he leaves. The server's side:
//      supabase/tests/crew_manage_test.sql; the real repository:
//      test/local_stack/crew_finish_local_stack_test.dart.
//   2. "A removed member loses the group's events at once on their own phone,
//      and can rejoin with a new code." The second test: Taylor's phone is
//      open on Events when Sam removes her; it lands on Join or start with no
//      message and her server reads show no events; she rejoins with a code
//      made after. "At once" is live: the real Realtime channel is a step on
//      two real phones (docs/sprints/sprint-8-phone-steps.md).
//   3. "After Make a new code, the old code is refused." The third test, on
//      Sam's phone and a friend's Join screen.
//   4. "Only the person who blocked can read that block, and the blocked
//      person can't tell." The fourth test: the Block on Alex's phone, and
//      nothing of it on Jordan's. Who may read the row is the database's:
//      supabase/tests/blocks_reports_test.sql and the local stack test.
//   5. "A group photo set on one phone shows on another, everywhere the
//      letter tile did." The fifth test: Crew's card, Home's card and Group
//      settings' header, on Jordan's phone, after Sam's. The bytes reaching
//      a phone through a signed link are the local stack test and a real
//      phone.
//   6. "A birth year is never sent to another phone." The sixth test: a
//      birth year on file for Jordan shows nowhere on Alex's or Sam's phone.
//      The fakes can't prove what the wire holds; supabase/tests/
//      crew_finish_access_test.sql and the local stack test do.
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';
import 'package:rounds/core/auth/stand_in/test_people.dart';
import 'package:rounds/core/clock/calendar_day.dart';
import 'package:rounds/core/clock/clock_time.dart';
import 'package:rounds/core/navigation/app_routes.dart';
import 'package:rounds/core/widgets/toast/toast_view.dart';
import 'package:rounds/core/widgets/sheet/app_sheet_panel.dart';
import 'package:rounds/core/widgets/widgets.dart';
import 'package:rounds/features/crew/crew_failure.dart';
import 'package:rounds/features/crew/crew_screen.dart';
import 'package:rounds/features/crew/group_mark.dart';
import 'package:rounds/features/crew/invite_new_code_button.dart';
import 'package:rounds/features/crew/invite_screen.dart';
import 'package:rounds/features/events/event_start.dart';
import 'package:rounds/features/home/home_screen.dart';
import 'package:rounds/features/join/join_or_start_screen.dart';
import 'package:rounds/features/manage/manage_screen.dart';
import 'package:rounds/features/manage/transfer_sheet.dart';
import 'package:rounds/features/profile/profile_draft.dart';

import '../../support/app_harness.dart';
import '../../support/fake_clock.dart';
import '../../support/fake_photos.dart';
import '../../support/fake_time_zone.dart';
import '../../support/friend_phones.dart';
import '../../support/real_font.dart';
import '../../support/router_path.dart';
import '../event/event_test_kit.dart' show noonInCentral;
import '../join/join_or_start_test_world.dart' hide sam, taylor;
import '../manage/manage_test_kit.dart' hide sam, jordan, alex;
import '../member/member_test_kit.dart' hide sam, jordan, alex;
import 'crew_test_kit.dart' hide button;

final sam = testPeople[0];
final jordan = testPeople[1];
final alex = testPeople[2];
final taylor = testPeople[6];

/// The Usuals on one server at noon on Nov 28 in Central, and a phone for
/// each of [people], on Central, not yet opened.
({FriendPhones server, Map<TestPerson, FriendPhone> phones}) usuals(
  List<TestPerson> people,
) {
  final server = FriendPhones(clock: FakeClock(noonInCentral));
  return (
    server: server,
    phones: {
      for (final person in people)
        person: FriendPhone(person, FakeTimeZone.central),
    },
  );
}

/// Taps [finder], after scrolling it into view, and lets everything settle.
Future<void> tapIt(WidgetTester tester, Finder finder) async {
  await tester.ensureVisible(finder);
  await tester.pumpAndSettle();
  await tester.tap(finder);
  await tester.pumpAndSettle();
}

/// Opens Group settings on the phone on screen.
Future<void> manage(WidgetTester tester) => openManage(tester);

/// Pulls whatever tab is on screen down, from its first scroll view.
Future<void> pullThisTabDown(WidgetTester tester) async {
  await tester.fling(
    find.byType(CustomScrollView).hitTestable().first,
    const Offset(0, 500),
    1000,
  );
  await tester.pumpAndSettle();
}

/// Checks the phone on screen is on Join or start a group: no tabs, no
/// toast.
void expectOnJoin(WidgetTester tester) {
  expect(find.byType(JoinOrStartScreen), findsOneWidget);
  expect(routerPath(tester), AppRoutes.join);
  expect(find.byType(AppTabBar), findsNothing);
  expect(find.byType(HomeScreen), findsNothing);
  expect(find.byType(AppToastView), findsNothing);
}

/// Taps Make a new code on Invite to group and confirms. Returns the code
/// then showing.
Future<void> makeNewCode(WidgetTester tester) async {
  await openInvite(tester);
  await tapIt(
    tester,
    find.descendant(
      of: find.byType(InviteScreen),
      matching: find.byType(InviteNewCodeButton),
    ),
  );
  await tapIt(
    tester,
    find
        .descendant(
          of: find.byType(AppSheetPanel),
          matching: find.widgetWithText(
            AppButton,
            strings.inviteNewCodeConfirm,
          ),
        )
        .first,
  );
}

/// Types [code] on Join or start a group and taps its button.
Future<void> tryCode(WidgetTester tester, String code) async {
  await typeInto(tester, codeField, code);
  await tapIt(tester, mainButton);
}

/// Everything written on the screen, one string, from the text the phone
/// draws and the fields it holds.
String allWords(WidgetTester tester) => [
  for (final text in tester.widgetList<RichText>(find.byType(RichText)))
    text.text.toPlainText(),
  for (final field in tester.widgetList<EditableText>(
    find.byType(EditableText),
  ))
    field.controller.text,
].join(' | ');

/// A year, such as a birth year, written anywhere on the screen.
final years = RegExp(r'\b(19|20)\d\d\b');

/// Checks no year is written on the phone on screen. It reads the words
/// first, so a screen that drew nothing can't pass.
void expectNoYear(WidgetTester tester) {
  final words = allWords(tester);
  expect(words, isNotEmpty);
  expect(years.firstMatch(words)?.group(0), isNull, reason: words);
}

void main() {
  setUpAll(() async {
    await loadRoboto();
    await loadRobotoAsIphoneFont();
  });

  testWidgets(
    'line 1: Sam, the owner, can\'t leave; he transfers to Jordan, is a '
    'member on both phones, and then he can',
    (tester) async {
      final (:server, :phones) = usuals([sam, jordan]);
      final sams = phones[sam]!;
      final jordans = phones[jordan]!;
      await server.restart(tester, jordans);
      await server.restart(tester, sams);

      // As the owner: Leave is turned off, saying why, and does nothing.
      await manage(tester);
      expect(leaveRow(), findsNothing);
      expect(
        onManage(find.text(strings.manageLeaveOwnerDetail)),
        findsOneWidget,
      );
      expect(onManage(find.text(strings.manageYouOwn(7))), findsOneWidget);
      // And the server refuses it, whatever the phone does.
      await expectLater(
        server.crew.leaveGroup(server.groupId),
        throwsA(
          isA<CrewFailure>().having(
            (failure) => failure.problem,
            'problem',
            CrewProblem.ownerMustTransfer,
          ),
        ),
      );
      expect(server.crew.groupOf(sam.id), server.groupId);
      expect(server.crew.ownerOf(server.groupId), sam.id);

      // Transfer, picking Jordan from the person tiles: the button names him.
      await tapIt(tester, manageRow(strings.manageTransfer));
      await tapIt(
        tester,
        find.descendant(
          of: find.byType(TransferPicker),
          matching: find.widgetWithText(AppPersonTile, 'Jordan'),
        ),
      );
      await tapIt(tester, sheetButton(strings.manageTransferTo('Jordan')));
      expect(server.crew.ownerOf(server.groupId), jordan.id);

      // Sam is a member afterwards: still in the group, told who owns it,
      // with Leave turned on and nothing of the owner's.
      expect(server.crew.groupOf(sam.id), server.groupId);
      expect(
        onManage(find.text('Jordan owns this group · 7 members')),
        findsOneWidget,
      );
      expect(leaveRow(), findsOneWidget);
      expect(manageRow(strings.manageTransfer), findsNothing);
      expect(manageRow(strings.manageGroupPhoto), findsNothing);
      // He is on Crew's list as a member, and Jordan, on his own phone, owns
      // it.
      await server.show(tester, jordans);
      await manage(tester);
      await pullThisTabDown(tester);
      expect(onManage(find.text(strings.manageYouOwn(7))), findsOneWidget);
      expect(manageRow(strings.manageTransfer), findsOneWidget);
      expect(removeButton('Sam'), findsOneWidget);

      // Now he can leave, and does, after being asked.
      await server.show(tester, sams);
      await tapIt(tester, leaveRow());
      expect(find.text(strings.manageLeaveTitle('The Usuals')), findsOneWidget);
      await tapIt(tester, sheetButton(strings.manageLeave));
      expect(server.crew.groupOf(sam.id), isNull);
      expect(server.crew.ownerOf(server.groupId), jordan.id);
      expect(routerPath(tester), AppRoutes.join);
      expect(find.byType(AppTabBar), findsNothing);
    },
  );

  testWidgets(
    'line 2: Sam removes Taylor; her phone, open on Events, goes to Join or '
    'start at once and shows none of the group\'s events; a new code brings '
    'her back to them',
    (tester) async {
      final (:server, :phones) = usuals([sam, taylor]);
      final sams = phones[sam]!;
      final taylors = phones[taylor]!;
      final id = server.events.addEvent(
        groupId: server.groupId,
        creatorId: sam.id,
        title: 'Game night',
        start: StartsAt(
          FakeTimeZone.central.momentAt(
            const CalendarDay(2026, 12, 5),
            const ClockTime(20, 0),
          ),
        ),
        placeName: 'Sam\'s place',
      );

      // Taylor's phone is open on the Events tab, and shows the event.
      await server.restart(tester, taylors);
      await tester.tap(tabBarLabel(strings.tabEvents));
      await tester.pumpAndSettle();
      expect(find.text('Game night'), findsWidgets);
      expect((await server.events.event(id)).event.title, 'Game night');

      // Sam removes her, on his phone, after being asked.
      await server.restart(tester, sams);
      await manage(tester);
      await tapIt(tester, removeButton('Taylor'));
      await tapIt(tester, sheetButton(strings.manageRemoveLabel('Taylor')));
      expect(server.crew.groupOf(taylor.id), isNull);
      expect(manageRow('Taylor'), findsNothing);
      await server.show(tester, sams);

      // Her phone: Join or start a group, nothing said, no tabs, no events.
      await server.show(tester, taylors);
      expectOnJoin(tester);
      expect(find.text('Game night'), findsNothing);
      expect(await server.events.upcoming(server.groupId, noonInCentral), []);
      expect(await server.events.hasAnyEvent(server.groupId), isFalse);
      await expectLater(
        server.crew.group(server.groupId),
        throwsA(
          isA<CrewFailure>().having(
            (failure) => failure.problem,
            'problem',
            CrewProblem.notAMember,
          ),
        ),
      );

      // Sam makes a new code; Taylor types it and is back, to the events.
      await server.show(tester, sams);
      await makeNewCode(tester);
      final newCode = server.crew.invites.entries
          .firstWhere((entry) => !entry.value.revoked)
          .key;
      await server.show(tester, taylors);
      await tryCode(tester, newCode);
      expect(server.crew.groupOf(taylor.id), server.groupId);
      expect(find.byType(AppTabBar), findsOneWidget);
      await tester.tap(tabBarLabel(strings.tabEvents));
      await tester.pumpAndSettle();
      expect(find.text('Game night'), findsWidgets);
    },
  );

  testWidgets(
    'line 3: after Sam makes a new code, the old one is refused on Taylor\'s '
    'phone, and the new one lets her in',
    (tester) async {
      final (:server, :phones) = usuals([sam, taylor]);
      final sams = phones[sam]!;
      final taylors = phones[taylor]!;
      // Taylor isn't in the group yet: she has the code Sam showed first.
      server.crew.removeElsewhere(server.groupId, taylor.id);

      await server.restart(tester, sams);
      await openInvite(tester);
      const oldCode = 'K7Q2XM';
      expect(find.text(oldCode), findsWidgets);
      await makeNewCode(tester);
      expect(find.text(oldCode), findsNothing);
      expect(find.text('P3R8TN'), findsWidgets);

      await server.restart(tester, taylors);
      expectOnJoin(tester);
      await tryCode(tester, oldCode);
      expect(server.crew.groupOf(taylor.id), isNull);
      expect(under(codeField, strings.joinCodeExpired), findsOneWidget);
      expectOnJoin(tester);

      await tryCode(tester, 'P3R8TN');
      expect(server.crew.groupOf(taylor.id), server.groupId);
      expect(find.byType(AppTabBar), findsOneWidget);
    },
  );

  testWidgets(
    'line 4: Alex blocks Jordan and sees it; Jordan\'s phone shows nothing '
    'of it, and nothing changes in the group',
    (tester) async {
      final (:server, :phones) = usuals([alex, jordan]);
      final alexs = phones[alex]!;
      final jordans = phones[jordan]!;
      await server.restart(tester, jordans);
      await server.restart(tester, alexs);

      await openMember(tester, jordan.id);
      await chooseFromMenu(tester, 'Block Jordan');
      await confirm(tester, 'Block Jordan');
      expect(onMember(find.text('You blocked Jordan')), findsOneWidget);
      expect(server.blocks.has(alex.id, jordan.id), isTrue);

      // Jordan's phone: Alex's profile is as it was, with Block and Report
      // both offered, no banner, no toast, and the block isn't his to read.
      await server.show(tester, jordans);
      expect(find.byType(AppToastView), findsNothing);
      await openMember(tester, alex.id);
      expect(onMember(find.text('You blocked Alex')), findsNothing);
      expect(onMember(find.textContaining('block')), findsNothing);
      await openMenu(tester);
      expect(inSheet('Block Alex'), findsOneWidget);
      expect(inSheet('Report Alex'), findsOneWidget);
      expect(inSheet(strings.memberUnblock), findsNothing);
      expect(server.blocks.has(jordan.id, alex.id), isFalse);
      expect(
        await server.blocks.isBlocked(blockerId: jordan.id, personId: alex.id),
        isFalse,
      );
      // Still in the group together: Crew lists him, as does Alex's.
      await tester.tap(
        find.descendant(of: sheet, matching: find.byType(AppIconButton)),
      );
      await tester.pumpAndSettle();
      GoRouter.of(tester.element(find.byType(AppTabBar))).go(AppRoutes.crew);
      await tester.pumpAndSettle();
      expect(rowFor('Alex'), findsOneWidget);
      expect(server.crew.groupOf(jordan.id), server.groupId);
      expect(server.crew.groupOf(alex.id), server.groupId);

      // Alex's phone still holds his block when he opens the app again.
      await server.restart(tester, alexs);
      await openMember(tester, jordan.id);
      expect(onMember(find.text('You blocked Jordan')), findsOneWidget);
    },
  );

  testWidgets(
    'line 5: Sam sets the group photo; Jordan\'s phone shows it on Crew\'s '
    'card, Home\'s card and Group settings, where the letter tile was',
    (tester) async {
      final (:server, :phones) = usuals([sam, jordan]);
      final sams = phones[sam]!;
      final jordans = phones[jordan]!;
      server.photoPicker.photo = testPhotoBytes;

      // Jordan's phone, open before there is a photo: Home, then Crew.
      await server.restart(tester, jordans);
      Finder mark(Type on) => find.descendant(
        of: find.descendant(
          of: find.byType(on),
          matching: find.byType(GroupCard),
        ),
        matching: find.byType(GroupMark),
      );
      // Home's card has the letter tile alone until there is a photo.
      expect(mark(HomeScreen), findsNothing);
      expect(
        find.descendant(
          of: find.byType(HomeScreen),
          matching: find.byType(GroupLetterTile),
        ),
        findsOneWidget,
      );
      await tester.tap(tabBarLabel(strings.tabCrew));
      await tester.pumpAndSettle();
      expect(tester.widget<GroupMark>(mark(CrewScreen)).photoPath, isNull);

      // Sam's phone: Group photo, Choose photo.
      await server.restart(tester, sams);
      await manage(tester);
      await tapIt(tester, manageRow(strings.manageGroupPhoto));
      await tapIt(tester, find.text(strings.managePhotoChoose));
      final path = server.crew.photoOf(server.groupId);
      expect(path, '${server.groupId}/photo-1.jpg');
      expect(server.groupPhotos.stored.keys, [path]);

      // Jordan's phone, still on Crew: pulled down, the card has the photo.
      await server.show(tester, jordans);
      expect(tester.widget<GroupMark>(mark(CrewScreen)).photoPath, isNull);
      await pullThisTabDown(tester);
      final onCrewCard = tester.widget<GroupMark>(mark(CrewScreen));
      expect(onCrewCard.photoPath, path);
      expect(
        find.descendant(
          of: find.byType(CrewScreen),
          matching: find.byType(Image),
        ),
        findsWidgets,
      );

      // Home's card, where the letter tile was, once Home reads again.
      await tester.tap(tabBarLabel(strings.tabHome));
      await tester.pumpAndSettle();
      await pullThisTabDown(tester);
      expect(tester.widget<GroupMark>(mark(HomeScreen)).photoPath, path);

      // And the header of Group settings, a member's.
      await tester.tap(tabBarLabel(strings.tabCrew));
      await tester.pumpAndSettle();
      await manage(tester);
      final header = find.descendant(
        of: find.byType(ManageScreen),
        matching: find.byType(GroupMark),
      );
      expect(tester.widget<GroupMark>(header).photoPath, path);
    },
  );

  testWidgets(
    'line 6: a birth year on file for Jordan shows on no other phone: not on '
    'Home, Crew, his profile, or Group settings',
    (tester) async {
      final (:server, :phones) = usuals([sam, alex]);
      final sams = phones[sam]!;
      final alexs = phones[alex]!;
      // Everyone has told the app a year; Jordan's is the one to look for.
      for (final (i, person) in testPeople.indexed) {
        await server.profiles.saveProfile(
          person.id,
          ProfileDraft(
            firstName: person.firstName,
            birthMonth: i + 1,
            birthDay: 10 + i,
            birthYear: 1980 + i * 3,
          ),
        );
      }

      // Alex, a member: Home, Crew with its birthdays, Jordan's profile and
      // Group settings.
      await server.restart(tester, alexs);
      expectNoYear(tester);
      await tester.tap(tabBarLabel(strings.tabCrew));
      await tester.pumpAndSettle();
      expect(find.textContaining('Feb 11'), findsWidgets);
      expectNoYear(tester);
      await openMember(tester, jordan.id);
      expect(onMember(find.text('Jordan')), findsOneWidget);
      expectNoYear(tester);
      expect(find.textContaining('1983'), findsNothing);
      await manage(tester);
      expectNoYear(tester);

      // Sam, the owner, whose Members list shows each birthday.
      await server.restart(tester, sams);
      expectNoYear(tester);
      await manage(tester);
      expect(
        onManage(find.text('Birthday Feb 11')),
        findsOneWidget,
        reason: 'Jordan\'s birthday is there, without its year',
      );
      expectNoYear(tester);
      await openMember(tester, jordan.id);
      expectNoYear(tester);
    },
  );
}
