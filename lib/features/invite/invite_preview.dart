import 'package:flutter/foundation.dart';

/// What an invite link shows before Join (Sprint 13, `MvpInvite`), read
/// from `invite_preview` by anyone holding the code, signed in or not.
@immutable
sealed class InvitePreview {
  const InvitePreview();
}

/// A live code: the group, who invited you, a few faces, and the next plan.
final class InviteLive extends InvitePreview {
  const InviteLive({
    required this.groupId,
    required this.groupName,
    required this.inviterName,
    required this.memberCount,
    required this.faces,
    required this.nextEvent,
  });

  final String groupId;
  final String groupName;

  /// The first name of whoever made this code.
  final String inviterName;

  /// Active members, the inviter included.
  final int memberCount;

  /// Up to three, in the server's order; the rest are "+n". Photos aren't
  /// shown before joining (their buckets are for members), so faces, the
  /// group and the inviter show as initials, as the board draws them.
  final List<InviteFace> faces;

  /// The soonest plan not cancelled, or null when nothing is planned.
  final InviteNextEvent? nextEvent;
}

/// Expired or replaced (`MvpInviteExpired`): only who to ask for a new one.
final class InviteExpired extends InvitePreview {
  const InviteExpired({required this.inviterName});

  /// Null when the server no longer knows who made it.
  final String? inviterName;
}

/// No invite has this code: shown as expired, with no name.
final class InviteUnknown extends InvitePreview {
  const InviteUnknown();
}

@immutable
class InviteFace {
  const InviteFace({required this.firstName});

  final String firstName;
}

@immutable
class InviteNextEvent {
  const InviteNextEvent({
    required this.title,
    required this.startsAt,
    required this.startsOn,
    required this.place,
  });

  final String title;

  /// An exact moment, shown in the phone's own time zone; null for a plan
  /// with a day and no time.
  final DateTime? startsAt;

  /// The day of a plan with no time, the same for everyone; null when
  /// [startsAt] is set.
  final DateTime? startsOn;

  /// Where, as the host typed it, or null.
  final String? place;
}
