import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import '../../core/auth/auth_providers.dart';
import '../../core/navigation/app_routes.dart';
import '../../core/theme/theme.dart';
import '../../core/widgets/widgets.dart';
import '../../l10n/generated/app_localizations.dart';
import '../sign_in/apple_sign_in_button.dart';
import 'invite_sheet_terms.dart';

/// Make your account (MvpInviteSheet), over the invite once Join is tapped
/// by someone not signed in: "Then you're in `<group>`.", Continue with
/// email, Continue with Apple where the phone offers it, and the terms
/// line once there is a terms page.
Future<void> showInviteSheet(
  BuildContext context, {
  required String code,
  required String groupName,
}) {
  final strings = AppLocalizations.of(context);
  return showAppSheet<void>(
    context: context,
    title: strings.invitePreviewSheetTitle,
    subtitle: strings.invitePreviewSheetSubtitle(groupName),
    builder: (context) => InviteSheet(code: code),
  );
}

/// The sheet's buttons and its terms line.
class InviteSheet extends ConsumerWidget {
  const InviteSheet({super.key, required this.code});

  final String code;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final strings = AppLocalizations.of(context);
    final terms = ref.watch(inviteTermsPageProvider);
    final apple = ref.watch(appleSignInProvider).available;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      mainAxisSize: MainAxisSize.min,
      spacing: AppSpacing.space2,
      children: [
        AppButton(
          label: strings.invitePreviewSheetEmail,
          tone: AppButtonTone.accent,
          // Beside Apple's button, its title size (decision 15).
          matchesAppleTitle: apple,
          onPressed: () {
            // The sheet goes first, so back from the email screen is the
            // invite, not the sheet again.
            final router = GoRouter.of(context);
            Navigator.of(context).pop();
            router.push(AppRoutes.inviteLinkEmail(code));
          },
        ),
        const AppleSignInButton(),
        if (terms != null)
          Padding(
            padding: const EdgeInsets.only(top: AppSpacing.space1),
            child: InviteSheetTerms(page: terms),
          ),
      ],
    );
  }
}
