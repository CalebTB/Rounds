import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../core/config/app_config.dart';
import '../../core/links/link_providers.dart';
import '../../core/theme/theme.dart';
import '../../core/widgets/widgets.dart';
import '../../l10n/generated/app_localizations.dart';

/// The terms page the Make your account sheet links, or null while there
/// is no domain to serve it from, when the sheet leaves its line out.
final inviteTermsPageProvider = Provider<Uri?>((ref) => AppConfig.termsPage);

/// "By continuing you agree to the Terms and Privacy Policy." under the
/// sheet's buttons (MvpInviteSheet), the link opening [page] in the
/// phone's browser (`TermsLine`).
class InviteSheetTerms extends ConsumerWidget {
  const InviteSheetTerms({super.key, required this.page});

  final Uri page;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final c = context.colors;
    final strings = AppLocalizations.of(context);
    final link = strings.invitePreviewSheetTermsLink;
    return TermsLine(
      line: strings.invitePreviewSheetTerms(link),
      link: link,
      color: c.textMuted,
      // The boards' links are `text` (`a{color:var(--text)}`).
      linkColor: c.text,
      onOpen: () => ref.read(linkOpenerProvider).open(page),
    );
  }
}
