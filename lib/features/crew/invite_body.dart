import 'package:material_ui/material_ui.dart';

import '../../core/config/app_config.dart';
import '../../core/theme/theme.dart';
import '../../core/widgets/widgets.dart';
import '../../l10n/generated/app_localizations.dart';
import 'crew_layout.dart';
import 'group_invite.dart';
import 'invite_code_row.dart';
import 'invite_share_button.dart';

/// Invite to group's page (MvpCrewInvite, decisions 1 to 3): "Invite
/// friends", the approved line naming the group, the Code row with Copy,
/// Share, and the day the code stops working.
///
/// Before the code lands, the Code row shows its skeleton and Share waits;
/// before the group's name lands, its line does. The QR, the Link row and
/// Make a new link wait (Sprint 1's "Not yet").
class InviteBody extends StatelessWidget {
  const InviteBody({super.key, required this.groupName, required this.invite});

  final String? groupName;
  final GroupInvite? invite;

  @override
  Widget build(BuildContext context) {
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
        CrewWidth(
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
              AppListGroup(children: [InviteCodeRow(code: live?.code)]),
              Padding(
                padding: const EdgeInsets.only(top: AppSpacing.space3),
                child: InviteShareButton(
                  message: name == null || live == null
                      ? null
                      : strings.inviteShareMessage(
                          name,
                          AppConfig.appName,
                          live.code,
                        ),
                ),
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
                    strings.inviteWorksUntil(live.expiresAt.toLocal()),
                    textAlign: TextAlign.center,
                    style: AppTextStyles.footnote.copyWith(color: c.textMuted),
                  ),
                ),
            ],
          ),
        ),
      ],
    );
  }
}
