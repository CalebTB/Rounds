import 'package:rounds/features/invite/invite_preview.dart';
import 'package:rounds/features/invite/invite_repository.dart';

import 'fake_crew_repository.dart';

/// `invite_preview` read off a [FakeCrewRepository]'s own invites, as the
/// server reads its table for anyone, signed in or not: a code that is
/// there and live shows [groupName] and [inviterName]; one revoked or past
/// its time reads expired; any other reads unknown. Codes are read in any
/// case, as the server reads them.
class FakeCrewInvitePreviews implements InviteRepository {
  FakeCrewInvitePreviews(
    this.crew, {
    required this.groupName,
    required this.inviterName,
    this.memberCount = 1,
  });

  final FakeCrewRepository crew;
  final String groupName;
  final String inviterName;
  final int memberCount;

  /// The codes asked, in order.
  final asked = <String>[];

  @override
  Future<InvitePreview> preview(String code) async {
    asked.add(code);
    final invite = crew.invites[code.toUpperCase()];
    if (invite == null) return const InviteUnknown();
    if (invite.revoked || !invite.expiresAt.isAfter(crew.now)) {
      return InviteExpired(inviterName: inviterName);
    }
    return InviteLive(
      groupId: invite.groupId,
      groupName: groupName,
      inviterName: inviterName,
      memberCount: memberCount,
      faces: [InviteFace(firstName: inviterName)],
      nextEvent: null,
    );
  }
}
