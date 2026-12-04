import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../core/config/app_config.dart';
import '../../core/links/link_providers.dart';
import '../../core/theme/theme.dart';
import '../../l10n/generated/app_localizations.dart';

/// The terms page the Make your account sheet links, or null while there
/// is no domain to serve it from, when the sheet leaves its line out.
final inviteTermsPageProvider = Provider<Uri?>((ref) => AppConfig.termsPage);

/// "By continuing you agree to the Terms and Privacy Policy." under the
/// sheet's buttons (MvpInviteSheet), the link opening [page] in the
/// phone's browser. The whole line is the target, at least `tap-min` tall.
class InviteSheetTerms extends ConsumerWidget {
  const InviteSheetTerms({super.key, required this.page});

  final Uri page;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final c = context.colors;
    final strings = AppLocalizations.of(context);
    final link = strings.invitePreviewSheetTermsLink;
    final line = strings.invitePreviewSheetTerms(link);
    final at = line.indexOf(link);
    final style = AppTextStyles.caption.copyWith(color: c.textMuted);
    final words = at < 0
        ? TextSpan(text: line)
        : TextSpan(
            children: [
              TextSpan(text: line.substring(0, at)),
              TextSpan(
                text: link,
                // The boards' links are `text` (`a{color:var(--text)}`).
                style: style.copyWith(
                  color: c.text,
                  decoration: TextDecoration.underline,
                  decorationColor: c.text,
                ),
              ),
              TextSpan(text: line.substring(at + link.length)),
            ],
          );
    return Semantics(
      link: true,
      child: GestureDetector(
        behavior: HitTestBehavior.opaque,
        onTap: () => ref.read(linkOpenerProvider).open(page),
        child: ConstrainedBox(
          constraints: const BoxConstraints(minHeight: AppSizes.tapMin),
          child: Center(
            child: Text.rich(words, textAlign: TextAlign.center, style: style),
          ),
        ),
      ),
    );
  }
}
