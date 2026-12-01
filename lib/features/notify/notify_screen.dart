import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../core/config/app_config.dart';
import '../../core/theme/theme.dart';
import '../../core/widgets/widgets.dart';
import '../../l10n/generated/app_localizations.dart';
import 'notify_answer.dart';
import 'notify_perks.dart';

/// Allow notifications (MvpNotify): Rounds' own ask, before the phone's
/// prompt, saying what notifications bring. Once per phone, after the last
/// setup step or at the next open for someone set up before Sprint 6.
/// Outside the tabs, with no tab bar, and nothing to go back to.
///
/// Turn on notifications shows the phone's own prompt; Not now never does
/// (set 1's build notes). Either one leads to Home: the router fades it in
/// once the answer is kept.
///
/// The heading and the rows scroll at large text; the two buttons are
/// pinned under them (`PinnedActionBody`), as the board draws them at the
/// bottom.
class NotifyScreen extends ConsumerWidget {
  const NotifyScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final strings = AppLocalizations.of(context);
    final answering = ref.watch(notifyAnswerProvider);
    final answer = ref.read(notifyAnswerProvider.notifier);
    return Scaffold(
      body: AppScreen(
        topBar: const _EmptyBar(),
        body: PinnedActionBody(
          content: const _Ask(),
          action: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            spacing: AppSpacing.space2,
            children: [
              AppButton(
                label: strings.notifyTurnOn,
                onPressed: answering ? null : answer.turnOn,
                disabledKeepsTone: true,
              ),
              AppButton(
                label: strings.notifyNotNow,
                size: AppButtonSize.medium,
                tone: AppButtonTone.quiet,
                onPressed: answering ? null : answer.notNow,
                disabledKeepsTone: true,
              ),
            ],
          ),
        ),
      ),
    );
  }
}

/// MvpNotify's bar: `top-bar` tall under the status bar, with nothing in
/// it, so the heading sits where a setup step's does.
class _EmptyBar extends StatelessWidget {
  const _EmptyBar();

  @override
  Widget build(BuildContext context) {
    return ColoredBox(
      color: context.colors.bg,
      child: SafeArea(
        bottom: false,
        child: ConstrainedBox(
          constraints: const BoxConstraints(minHeight: AppSizes.topBar),
        ),
      ),
    );
  }
}

/// The heading and its line, `space-2` apart, then the rows `space-6`
/// below.
class _Ask extends StatelessWidget {
  const _Ask();

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    final strings = AppLocalizations.of(context);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      spacing: AppSpacing.space6,
      children: [
        Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          spacing: AppSpacing.space2,
          children: [
            Semantics(
              header: true,
              child: OneWordFits(
                strings.notifyTitle,
                style: AppTextStyles.title1.copyWith(color: c.text),
              ),
            ),
            OneWordFits(
              strings.notifyNote(AppConfig.appName),
              style: AppTextStyles.body.copyWith(color: c.textMuted),
            ),
          ],
        ),
        const NotifyPerks(),
      ],
    );
  }
}
