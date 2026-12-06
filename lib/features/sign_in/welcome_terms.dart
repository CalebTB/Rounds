import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../core/config/app_config.dart';
import '../../core/links/link_providers.dart';
import '../../core/theme/theme.dart';
import '../../core/widgets/widgets.dart';
import '../../l10n/generated/app_localizations.dart';

/// The terms page Welcome links, the terms and privacy together, or null
/// while there is no domain to serve it from, when Welcome leaves its line
/// out.
final welcomeTermsPageProvider = Provider<Uri?>((ref) => AppConfig.termsPage);

/// "By continuing you agree to the Terms and Privacy Policy." under Log in
/// (MvpWelcome): `caption` in `on-plum-muted`, `space-1` further down than
/// the buttons' gap, the link in `on-plum` opening [page] in the phone's
/// browser (`TermsLine`).
class WelcomeTerms extends ConsumerWidget {
  const WelcomeTerms({super.key, required this.page});

  final Uri page;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final c = context.colors;
    final strings = AppLocalizations.of(context);
    final link = strings.welcomeTermsLink;
    return Padding(
      padding: const EdgeInsets.only(top: AppSpacing.space1),
      child: TermsLine(
        line: strings.welcomeTerms(link),
        link: link,
        color: c.onPlumMuted,
        // The boards' links are `text`, which is lost on the plum: here it
        // is `on-plum`, as Log in is.
        linkColor: c.onPlum,
        onOpen: () => ref.read(linkOpenerProvider).open(page),
      ),
    );
  }
}
