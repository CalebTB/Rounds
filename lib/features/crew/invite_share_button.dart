import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../core/share/share_providers.dart';
import '../../core/widgets/widgets.dart';
import '../../l10n/generated/app_localizations.dart';

/// Invite to group's Share: in `fill` beside the plum Text it, as
/// MvpCrewInvite draws it from Sprint 13 (until then it stood alone, full
/// width and plum, decision 2). It opens the phone's own share sheet with
/// [message], which carries the code.
///
/// Disabled until there is a message. A second tap while the sheet is
/// opening does nothing. When the sheet won't open, a problem toast says
/// so, and its Retry opens it again.
class InviteShareButton extends ConsumerStatefulWidget {
  const InviteShareButton({super.key, required this.message});

  final String? message;

  @override
  ConsumerState<InviteShareButton> createState() => _InviteShareButtonState();
}

class _InviteShareButtonState extends ConsumerState<InviteShareButton> {
  bool _opening = false;

  Future<void> _share(String message) async {
    if (_opening) return;
    _opening = true;
    final strings = AppLocalizations.of(context);
    final toasts = ToastHost.maybeOf(context);
    final box = context.findRenderObject() as RenderBox?;
    final origin = box == null || !box.hasSize
        ? null
        : box.localToGlobal(Offset.zero) & box.size;
    try {
      await ref.read(shareSheetProvider).shareText(message, origin: origin);
    } catch (_) {
      toasts?.show(
        AppToastMessage.problem(
          strings.inviteShareFailed,
          onRetry: () {
            if (mounted) _share(message);
          },
        ),
      );
    } finally {
      _opening = false;
    }
  }

  @override
  Widget build(BuildContext context) {
    final message = widget.message;
    return AppButton(
      label: AppLocalizations.of(context).inviteShare,
      icon: AppIcons.share,
      tone: AppButtonTone.secondary,
      onPressed: message == null ? null : () => _share(message),
    );
  }
}
