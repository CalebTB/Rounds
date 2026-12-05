import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import '../../core/config/app_config.dart';
import '../../core/navigation/app_routes.dart';
import '../../core/setup/setup_stage.dart';
import '../../core/theme/theme.dart';
import '../../core/widgets/brand/circles_apart.dart';
import '../../core/widgets/widgets.dart';
import '../../l10n/generated/app_localizations.dart';
import 'invite_link_frame.dart';
import 'invite_link_outcome.dart';

/// An invite that has expired, was replaced, or never was (MvpInviteExpired):
/// who to ask for a new link, when the server still knows ([inviterName]),
/// Enter a code for someone not in a group yet, and Go to Rounds.
class InviteLinkExpired extends StatelessWidget {
  const InviteLinkExpired({
    super.key,
    required this.inviterName,
    required this.stage,
  });

  final String? inviterName;
  final SetupStage stage;

  @override
  Widget build(BuildContext context) {
    final strings = AppLocalizations.of(context);
    final name = inviterName;
    // Someone in a group has no code to type: Rounds is one group at a time.
    final inGroup = stage == SetupStage.ready;
    final String? codeRoute = switch (stage) {
      SetupStage.signedOut => AppRoutes.signIn,
      SetupStage.needsProfile || SetupStage.needsGroup => AppRoutes.join,
      _ => null,
    };
    final message = switch ((name, inGroup)) {
      (null, false) => strings.invitePreviewExpiredAskNoName,
      (null, true) => strings.invitePreviewExpiredAskNoNameInGroup,
      (final String who, false) => strings.invitePreviewExpiredAsk(who),
      (final String who, true) => strings.invitePreviewExpiredAskInGroup(who),
    };
    return InviteLinkFrame(
      middle: InviteLinkOutcome(
        picture: const CirclesApart(height: AppSizes.avatarLg),
        title: strings.invitePreviewExpiredTitle,
        message: message,
        actions: [
          if (codeRoute != null)
            AppButton(
              label: strings.invitePreviewEnterCode,
              size: AppButtonSize.medium,
              tone: AppButtonTone.secondary,
              onPressed: () => context.go(codeRoute),
            ),
          AppButton(
            label: strings.invitePreviewGoToApp(AppConfig.appName),
            size: AppButtonSize.medium,
            tone: AppButtonTone.quiet,
            onPressed: () => context.go(AppRoutes.home),
          ),
        ],
      ),
    );
  }
}
