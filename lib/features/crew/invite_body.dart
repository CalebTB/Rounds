import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../core/clock/time_zone_provider.dart';
import '../../core/config/app_config.dart';
import '../../core/links/invite_links.dart';
import '../../core/theme/theme.dart';
import '../../core/widgets/widgets.dart';
import '../../l10n/generated/app_localizations.dart';
import 'group_invite.dart';
import 'invite_code_row.dart';
import 'invite_link_row.dart';
import 'invite_new_code_button.dart';
import 'invite_code_text.dart';
import 'invite_qr_card.dart';
import 'invite_share_button.dart';
import 'invite_text_button.dart';

/// Invite to group's page (MvpCrewInvite, decisions 1 to 3): "Invite
/// friends", the line naming the group, the QR drawn from the invite link
/// (Sprint 13), the Code and Link rows with Copy, Text it and Share side by
/// side, and the day the code stops working, on the phone's own calendar
/// (decision 3), read through the phone's zone; then, once the code is
/// there, Make a new link under it (MvpCrewInviteNew).
///
/// Before the code lands, the QR and both rows show their skeletons and
/// Text it and Share wait; before the group's name lands, its line does.
/// A new link replaces the QR, the code and the link together, as all
/// three come from [invite].
class InviteBody extends ConsumerWidget {
  const InviteBody({
    super.key,
    required this.groupName,
    required this.invite,
    this.groupId,
  });

  final String? groupName;
  final GroupInvite? invite;

  /// The group, for Make a new code; without it there is none.
  final String? groupId;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final c = context.colors;
    final strings = AppLocalizations.of(context);
    final name = groupName;
    final live = invite;
    return ListView(
      padding: const EdgeInsets.only(
        top: AppSpacing.space2,
        bottom: AppSpacing.space6,
      ),
      children: [
        ContentMargins(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Padding(
                padding: const EdgeInsets.fromLTRB(
                  AppSpacing.space1,
                  0,
                  AppSpacing.space1,
                  AppSpacing.space1,
                ),
                child: Semantics(
                  header: true,
                  child: Text(
                    strings.inviteTitle,
                    style: AppTextStyles.title1.copyWith(color: c.text),
                  ),
                ),
              ),
              Padding(
                padding: const EdgeInsets.fromLTRB(
                  AppSpacing.space1,
                  0,
                  AppSpacing.space1,
                  AppSpacing.space4,
                ),
                child: name == null
                    ? QuietStart(
                        child: SkeletonText(
                          style: AppTextStyles.callout,
                          widthFactor:
                              ComponentAmounts.skeletonTitleWidths.first,
                        ),
                      )
                    : Text(
                        strings.inviteNote(name),
                        style: AppTextStyles.callout.copyWith(
                          color: c.textMuted,
                        ),
                      ),
              ),
              InviteQrCard(code: live?.code, groupName: name),
              Padding(
                padding: const EdgeInsets.only(top: AppSpacing.space3),
                child: AppListGroup(
                  children: [
                    InviteCodeRow(code: live?.code),
                    InviteLinkRow(code: live?.code),
                  ],
                ),
              ),
              Padding(
                padding: const EdgeInsets.only(top: AppSpacing.space3),
                child: _SendButtons(groupName: name, code: live?.code),
              ),
              if (live != null)
                Padding(
                  padding: const EdgeInsets.fromLTRB(
                    AppSpacing.space1,
                    AppSpacing.space3,
                    AppSpacing.space1,
                    0,
                  ),
                  child: Text(
                    strings.inviteWorksUntil(
                      ref
                          .watch(phoneTimeZoneProvider)
                          .wallClock(live.expiresAt),
                    ),
                    textAlign: TextAlign.center,
                    style: AppTextStyles.footnote.copyWith(color: c.textMuted),
                  ),
                ),
              if (live != null && groupId != null)
                InviteNewCodeButton(groupId: groupId!),
            ],
          ),
        ),
      ],
    );
  }
}

/// Text it and Share, side by side and as tall as each other, `space-2`
/// apart (MvpCrewInvite): each takes half the width, and its label wraps
/// at large text sizes rather than breaking.
class _SendButtons extends StatelessWidget {
  const _SendButtons({required this.groupName, required this.code});

  final String? groupName;
  final String? code;

  @override
  Widget build(BuildContext context) {
    final strings = AppLocalizations.of(context);
    final name = groupName;
    final value = code;
    final ready = name != null && value != null;
    return IntrinsicHeight(
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        spacing: AppSpacing.space2,
        children: [
          Expanded(
            child: InviteTextButton(
              message: ready
                  ? strings.crewInviteLinkTextMessage(
                      name,
                      AppConfig.appName,
                      InviteLinks.build(value).toString(),
                    )
                  : null,
            ),
          ),
          Expanded(
            child: InviteShareButton(
              message: ready
                  ? strings.inviteShareMessage(
                      name,
                      AppConfig.appName,
                      InviteLinks.build(value).toString(),
                      InviteCodeText.shown(value),
                    )
                  : null,
            ),
          ),
        ],
      ),
    );
  }
}
