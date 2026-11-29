import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../core/auth/session_lapse.dart';
import '../../core/config/app_config.dart';
import '../../core/theme/theme.dart';
import '../../core/widgets/widgets.dart';
import '../../l10n/generated/app_localizations.dart';

/// "You've been signed out" (MvpSysSignedOut): what a lapsed session shows
/// (Sprint 4, decision 6), with the mark and the wordmark in the bar and
/// the error state's layout in the middle, `space-2` further in than the
/// screen's margin. Sign in again is done with it, and the router goes to
/// Welcome.
///
/// It scrolls when the text is large.
class SignedOutScreen extends ConsumerWidget {
  const SignedOutScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final strings = AppLocalizations.of(context);
    return Scaffold(
      body: AppScreen(
        topBar: const AppTopBar.brand(),
        body: SafeArea(
          top: false,
          child: CustomScrollView(
            slivers: [
              SliverFillRemaining(
                hasScrollBody: false,
                child: Center(
                  child: Padding(
                    padding: const EdgeInsets.symmetric(
                      horizontal: AppSpacing.space2,
                    ),
                    child: ConstrainedBox(
                      constraints: const BoxConstraints(
                        maxWidth: AppSizes.contentMax,
                      ),
                      child: ErrorState.action(
                        title: strings.signedOutTitle,
                        message: strings.signedOutMessage(AppConfig.appName),
                        actionLabel: strings.signedOutSignInAgain,
                        onAction: () => ref
                            .read(sessionLapseProvider.notifier)
                            .acknowledge(),
                      ),
                    ),
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
