import 'package:flutter/widgets.dart';

/// An invite link (Sprint 13): the group and Join (MvpInvite), the Make
/// your account sheet over it (MvpInviteSheet), expired (MvpInviteExpired),
/// already a member (MvpInviteMember) and already in another group
/// (decision 6). At `AppRoutes.inviteLink(code)`.
class InviteLinkScreen extends StatelessWidget {
  const InviteLinkScreen({super.key, required this.code});

  /// Upper case, as `InviteLinks.codeIn` read it.
  final String code;

  @override
  Widget build(BuildContext context) => const SizedBox.shrink();
}
