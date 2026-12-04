import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../core/links/link_providers.dart';
import '../../core/widgets/widgets.dart';
import '../../l10n/generated/app_localizations.dart';
import 'invite_text_message.dart';

/// Invite to group's Text it (MvpCrewInvite; Sprint 13): plum, beside
/// Share. It opens the phone's own Messages with [message], which carries
/// the invite link, typed and no one chosen yet (`inviteTextMessage`,
/// through `LinkOpener`).
///
/// Disabled until there is a message. A second tap while Messages is
/// opening does nothing. When Messages won't open, a problem toast says
/// so, and its Retry opens it again.
class InviteTextButton extends ConsumerStatefulWidget {
  const InviteTextButton({super.key, required this.message});

  final String? message;

  @override
  ConsumerState<InviteTextButton> createState() => _InviteTextButtonState();
}

class _InviteTextButtonState extends ConsumerState<InviteTextButton> {
  bool _opening = false;

  Future<void> _text(String message) async {
    if (_opening) return;
    _opening = true;
    final strings = AppLocalizations.of(context);
    final toasts = ToastHost.maybeOf(context);
    final opener = ref.read(linkOpenerProvider);
    final opened = await opener.open(inviteTextMessage(message));
    _opening = false;
    if (opened) return;
    toasts?.show(
      AppToastMessage.problem(
        strings.crewInviteLinkTextFailed,
        onRetry: () {
          if (mounted) _text(message);
        },
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final message = widget.message;
    return AppButton(
      label: AppLocalizations.of(context).crewInviteLinkTextIt,
      icon: AppIcons.message,
      onPressed: message == null ? null : () => _text(message),
    );
  }
}
