import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../core/clock/time_zone_provider.dart';
import '../../core/theme/theme.dart';
import '../../core/widgets/widgets.dart';
import '../../l10n/generated/app_localizations.dart';
import 'invite_link_frame.dart';
import 'invite_link_up_next.dart';
import 'invite_preview.dart';

/// The invite (MvpInvite): the group's letter tile, who invited you, the
/// group's name, a few faces and how many are there, the next plan, and
/// Join `<group>`. No photos: before joining, the group's and its members'
/// aren't anyone else's to see, so they show as letters, as the board
/// draws them.
///
/// [accountFirst] adds "You'll make a quick account first…" under Join,
/// for someone not signed in.
class InviteLinkLive extends ConsumerWidget {
  const InviteLinkLive({
    super.key,
    required this.invite,
    required this.accountFirst,
    required this.onJoin,
  });

  final InviteLive invite;
  final bool accountFirst;
  final VoidCallback onJoin;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final c = context.colors;
    final strings = AppLocalizations.of(context);
    final plan = invite.nextEvent;
    final day = plan == null
        ? null
        : inviteNextDay(plan, ref.watch(phoneTimeZoneProvider));
    final members = strings.invitePreviewMembers(invite.memberCount);
    final middle = Column(
      mainAxisSize: MainAxisSize.min,
      crossAxisAlignment: CrossAxisAlignment.stretch,
      spacing: AppSpacing.space2,
      children: [
        Center(child: GroupLetterTile(name: invite.groupName)),
        Padding(
          padding: const EdgeInsets.only(top: AppSpacing.space2),
          child: Text(
            strings.invitePreviewInvitedBy(invite.inviterName),
            textAlign: TextAlign.center,
            style: AppTextStyles.callout.copyWith(color: c.textMuted),
          ),
        ),
        Semantics(
          header: true,
          child: WidestWordFits(
            child: Text(
              invite.groupName,
              textAlign: TextAlign.center,
              style: AppTextStyles.title1.copyWith(color: c.text),
            ),
          ),
        ),
        Padding(
          padding: const EdgeInsets.only(
            top: AppSpacing.space2,
            bottom: AppSpacing.space5,
          ),
          child: Wrap(
            alignment: WrapAlignment.center,
            crossAxisAlignment: WrapCrossAlignment.center,
            spacing: AppSpacing.space2,
            runSpacing: AppSpacing.space1,
            children: [
              // The line beside it says how many; the faces are a picture.
              ExcludeSemantics(
                child: AppAvatarStack(
                  people: [
                    for (final (i, face) in invite.faces.indexed)
                      (
                        name: face.firstName,
                        color: AvatarColor.forJoinOrder(i),
                        photo: null,
                        id: null,
                      ),
                  ],
                  faceless: (invite.memberCount - invite.faces.length).clamp(
                    0,
                    invite.memberCount,
                  ),
                  semanticLabel: members,
                  ring: c.bg,
                ),
              ),
              Text(
                members,
                textAlign: TextAlign.center,
                style: AppTextStyles.footnote.copyWith(color: c.textMuted),
              ),
            ],
          ),
        ),
        if (plan != null && day != null) InviteLinkUpNext(plan: plan, day: day),
      ],
    );
    return InviteLinkFrame(
      middle: middle,
      bottom: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        mainAxisSize: MainAxisSize.min,
        spacing: AppSpacing.space2,
        children: [
          AppButton(
            label: strings.invitePreviewJoin(invite.groupName),
            tone: AppButtonTone.accent,
            onPressed: onJoin,
          ),
          if (accountFirst)
            Padding(
              padding: const EdgeInsets.only(top: AppSpacing.space1),
              child: Text(
                strings.invitePreviewAccountFirst,
                textAlign: TextAlign.center,
                style: AppTextStyles.caption.copyWith(color: c.textMuted),
              ),
            ),
        ],
      ),
    );
  }
}
