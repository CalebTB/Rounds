import 'package:flutter/services.dart';
import 'package:material_ui/material_ui.dart';

import '../../core/config/app_config.dart';
import '../../core/theme/theme.dart';
import '../../core/widgets/widgets.dart';
import '../../l10n/generated/app_localizations.dart';
import 'welcome_actions.dart';

/// Welcome (MvpWelcome): where a signed-out person lands. On `plum`, the
/// mark and the wordmark with the line under them in the middle, and the
/// ways in at the bottom (`WelcomeActions`).
///
/// No Terms and Privacy line until those pages exist (Sprint 4, decision
/// 4). It is light in both themes (design system README); the app is light
/// only until the dark sprint.
///
/// The status bar's clock and icons are light over the plum while it shows
/// (`SystemBars.onPlum`); every other screen has the app root's dark ones.
///
/// When the text is large or the phone small it scrolls, the buttons
/// still under the rest.
class WelcomeScreen extends StatelessWidget {
  const WelcomeScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    return AnnotatedRegion<SystemUiOverlayStyle>(
      value: SystemBars.onPlum,
      child: Scaffold(
        backgroundColor: c.plum,
        body: SafeArea(
          minimum: const EdgeInsets.only(bottom: AppSpacing.space4),
          child: CustomScrollView(
            slivers: [
              SliverFillRemaining(
                hasScrollBody: false,
                child: Padding(
                  padding: const EdgeInsets.symmetric(
                    horizontal: AppSpacing.space6,
                  ),
                  child: Center(
                    child: ConstrainedBox(
                      constraints: const BoxConstraints(
                        maxWidth: AppSizes.contentMax,
                      ),
                      child: const Column(
                        crossAxisAlignment: CrossAxisAlignment.stretch,
                        children: [
                          Expanded(child: Center(child: _Brand())),
                          WelcomeActions(),
                        ],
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

/// The mark, the wordmark and the line, `space-4` apart, in the middle.
///
/// The mark and the wordmark are the brand, not reading text: they keep
/// their size at every text size, and a screen reader hears the app's name
/// once. The line is at most 30 characters wide, and shrinks rather than
/// break a word.
class _Brand extends StatelessWidget {
  const _Brand();

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: AppSpacing.space6),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        spacing: AppSpacing.space4,
        children: [
          Semantics(
            label: AppConfig.appName,
            header: true,
            excludeSemantics: true,
            child: Column(
              mainAxisSize: MainAxisSize.min,
              spacing: AppSpacing.space4,
              children: [
                CirclesMark(
                  colors: MarkColors.onPlum(c),
                  size: ComponentAmounts.welcomeMark,
                ),
                FittedBox(
                  fit: BoxFit.scaleDown,
                  child: Text(
                    AppConfig.wordmark,
                    maxLines: 1,
                    textScaler: TextScaler.noScaling,
                    style: AppTextStyles.wordmarkLg.copyWith(color: c.onPlum),
                  ),
                ),
              ],
            ),
          ),
          MaxCharacters(
            characters: ComponentAmounts.messageMaxCharacters,
            style: AppTextStyles.body,
            child: WidestWordFits(
              child: Text(
                AppLocalizations.of(context).welcomeLine,
                textAlign: TextAlign.center,
                style: AppTextStyles.body.copyWith(color: c.onPlumMuted),
              ),
            ),
          ),
        ],
      ),
    );
  }
}
