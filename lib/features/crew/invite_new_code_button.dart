import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../core/theme/theme.dart';
import '../../core/widgets/widgets.dart';
import '../../l10n/generated/app_localizations.dart';
import 'invite_new_code.dart';
import 'invite_new_code_sheet.dart';

/// Make a new link, the quiet link under "Works until" on Invite to group
/// (MvpCrewInviteNew; "Make a new code" until Sprint 13): `label` in `text`, underlined as the board's link,
/// on a `tap-min` target.
///
/// It asks first (`askToMakeNewCode`), then makes the code
/// (`inviteNewCodeProvider`): the new QR, code and link show and a toast
/// says the old one no longer works. When it can't be made, a problem
/// toast says so, the old one stays, and Retry makes it without asking
/// again. While it is made the link can't be tapped again.
class InviteNewCodeButton extends ConsumerWidget {
  const InviteNewCodeButton({super.key, required this.groupId});

  final String groupId;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final c = context.colors;
    final strings = AppLocalizations.of(context);
    final making = ref.watch(
      inviteNewCodeProvider(groupId).select((code) => code.making),
    );
    return Center(
      child: Pressable(
        onTap: making ? null : () => _ask(context, ref),
        child: ConstrainedBox(
          constraints: const BoxConstraints(
            minWidth: AppSizes.tapMin,
            minHeight: AppSizes.tapMin,
          ),
          child: Center(
            widthFactor: 1,
            heightFactor: 1,
            child: Text(
              strings.inviteNewCode,
              textAlign: TextAlign.center,
              style: AppTextStyles.label.copyWith(
                color: making ? c.textSubtle : c.text,
                decoration: TextDecoration.underline,
                decorationColor: making ? c.textSubtle : c.text,
              ),
            ),
          ),
        ),
      ),
    );
  }

  Future<void> _ask(BuildContext context, WidgetRef ref) async {
    if (!await askToMakeNewCode(context)) return;
    if (!context.mounted) return;
    await _make(
      ref.read(inviteNewCodeProvider(groupId).notifier),
      ToastHost.of(context),
      AppLocalizations.of(context),
    );
  }

  /// Makes the code and says how it went; Retry comes back here.
  static Future<void> _make(
    InviteNewCodeController controller,
    ToastController toasts,
    AppLocalizations strings,
  ) async {
    if (await controller.make()) {
      toasts.show(AppToastMessage.confirm(strings.inviteNewCodeMade));
      return;
    }
    toasts.show(
      AppToastMessage.problem(
        strings.inviteNewCodeFailed,
        onRetry: () => _make(controller, toasts, strings),
      ),
    );
  }
}
