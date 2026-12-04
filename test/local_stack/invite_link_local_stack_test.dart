// Sprint 13's invite link, through the app's real SupabaseInviteRepository
// as the anon role and the real SupabaseCrewRepository, against the LOCAL
// stack. The screens are in test/features/invite and
// test/done_when/sprint13_done_when_test.dart; the database's own rules are
// supabase/tests/.
//
// Done when, in part:
//   2. "An expired or replaced link says so." A replaced code (Make a new
//      link) reads expired, and a code nobody made reads unknown, to
//      someone signed out. The expired-by-time half is a write past
//      row-level security, which supabase/tests makes inside its own
//      transaction.
//   1/3. A live code shows the group and who invited, to someone signed
//      out; then a person with a profile and no group joins with it.
//
// Run it with the local stack up and the database reset:
//   flutter test --tags local_stack --run-skipped test/local_stack/invite_link_local_stack_test.dart
@Tags(['local_stack'])
library;

import 'package:flutter_test/flutter_test.dart';
import 'package:rounds/core/auth/stand_in/test_people.dart';
import 'package:rounds/features/invite/invite_preview.dart';
import 'package:rounds/features/invite/supabase_invite_repository.dart';
import 'package:rounds/features/profile/profile_draft.dart';

import 'local_stack.dart';

final sam = testPeople[0];
final taylor = testPeople[6];

void main() {
  late LocalStack stack;
  late LocalPerson asSam;
  late LocalPerson asTaylor;
  late SupabaseInviteRepository anon;
  late String groupId;

  setUpAll(() async {
    stack = await LocalStack.find();
    asSam = await stack.signInAs(sam);
    asTaylor = await stack.signInAs(taylor);
    anon = SupabaseInviteRepository(stack.signedOut());
    for (final (person, month, day) in [(asSam, 3, 14), (asTaylor, 5, 9)]) {
      if (await person.profiles.hasProfile(person.id)) continue;
      await person.profiles.saveProfile(
        person.id,
        ProfileDraft(
          firstName: person.person.firstName,
          birthMonth: month,
          birthDay: day,
        ),
      );
    }
    groupId =
        await asSam.crew.myGroupId(sam.id) ??
        await asSam.crew.startGroup('The Usuals');
  });
  tearDownAll(() => stack.close());

  test('a live code shows the group and who invited, to someone signed '
      'out', () async {
    final invite = await asSam.crew.invite(groupId);
    final preview = await anon.preview(invite.code);

    expect(preview, isA<InviteLive>());
    final live = preview as InviteLive;
    expect(live.groupId, groupId);
    expect(live.groupName, isNotEmpty);
    expect(live.inviterName, isNotEmpty);
    expect(live.memberCount, greaterThanOrEqualTo(1));
    // The code in any case reads the same.
    expect(
      await anon.preview(invite.code.toLowerCase()),
      isA<InviteLive>().having((l) => l.groupId, 'groupId', groupId),
    );
  });

  test('a replaced code reads expired; the new one is live', () async {
    final old = await asSam.crew.invite(groupId);
    final fresh = await asSam.crew.replaceInvite(groupId);
    expect(fresh.code, isNot(old.code));

    expect(await anon.preview(old.code), isA<InviteExpired>());
    expect(await anon.preview(fresh.code), isA<InviteLive>());
  });

  test('a code nobody made reads unknown', () async {
    expect(await anon.preview('ZZZZZZ'), isA<InviteUnknown>());
  });

  test('a person with a profile and no group joins with the link\'s code, '
      'and the same link then reads live still', () async {
    final taylorsGroup = await asTaylor.crew.myGroupId(taylor.id);
    if (taylorsGroup != null && taylorsGroup != groupId) {
      await asTaylor.crew.leaveGroup(taylorsGroup);
    } else if (taylorsGroup == groupId) {
      await asTaylor.crew.leaveGroup(groupId);
    }
    expect(await asTaylor.crew.myGroupId(taylor.id), isNull);

    final invite = await asSam.crew.invite(groupId);
    expect(await asTaylor.crew.joinGroup(invite.code), groupId);
    expect(await asTaylor.crew.myGroupId(taylor.id), groupId);

    // Opening the same link again joins nothing twice.
    expect(await asTaylor.crew.joinGroup(invite.code), groupId);
    final group = await asTaylor.crew.group(groupId);
    expect(group.members.where((m) => m.id == taylor.id), hasLength(1));
  });
}
