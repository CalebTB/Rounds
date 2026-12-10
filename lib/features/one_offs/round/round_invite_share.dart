import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../../core/config/app_config.dart';
import '../../../core/links/invite_links.dart';
import '../../../core/share/share_providers.dart';
import '../../../core/theme/theme.dart';
import '../../../core/widgets/widgets.dart';
import '../../../l10n/generated/app_localizations.dart';
import '../../crew/crew_providers.dart';
import '../../crew/invite_code_text.dart';

/// Sends the guests from the web who came the new group's invite link
/// (V2RoundGroup, "The others get the group's invite link"): the phone's
/// own share sheet, with Invite to group's own message and the group's
/// live code (`groupInviteProvider`). When the code can't be had, or the
/// sheet won't open, a problem toast says so, and its Retry tries again.
Future<void> shareRoundInvite(
  BuildContext context, {
  required String groupId,
  required String groupName,
  Rect? origin,
}) async {
  final container = ProviderScope.containerOf(context, listen: false);
  final strings = AppLocalizations.of(context);
  final toasts = ToastHost.maybeOf(context);
  Future<void> send() async {
    final invite = groupInviteProvider(groupId);
    final held = container.listen(invite, (_, _) {});
    try {
      final code =
          (await container
                  .read(invite.future)
                  .timeout(LoadingTiming.giveUpAfter))
              .code;
      await container
          .read(shareSheetProvider)
          .shareText(
            strings.inviteShareMessage(
              groupName,
              AppConfig.appName,
              InviteLinks.build(code).toString(),
              InviteCodeText.shown(code),
            ),
            origin: origin,
          );
    } catch (_) {
      container.invalidate(invite);
      toasts?.show(
        AppToastMessage.problem(strings.roundShareFailed, onRetry: send),
      );
    } finally {
      held.close();
    }
  }

  await send();
}
