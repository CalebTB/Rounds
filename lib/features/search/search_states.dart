import 'package:material_ui/material_ui.dart';

import '../../core/theme/theme.dart';
import '../../core/widgets/widgets.dart';
import '../../l10n/generated/app_localizations.dart';

/// Nothing found for [query]: the glass in a circle, "Nothing for
/// “lkae”" and what to try (V2SearchNothing).
class SearchNothing extends StatelessWidget {
  const SearchNothing({super.key, required this.query});

  final String query;

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    final strings = AppLocalizations.of(context);
    return _SearchWords(
      top: SearchAmounts.nothingTop,
      title: strings.searchNothingTitle(query.trim()),
      body: strings.searchNothingBody,
      above: Padding(
        padding: const EdgeInsets.only(bottom: AppSpacing.space2),
        child: DecoratedBox(
          decoration: BoxDecoration(color: c.fill, shape: BoxShape.circle),
          child: Padding(
            padding: const EdgeInsets.all(
              (AppSizes.avatarLg - SearchAmounts.nothingIcon) / 2,
            ),
            child: AppIcon(
              AppIcons.searchLight,
              size: SearchAmounts.nothingIcon,
              color: c.textMuted,
            ),
          ),
        ),
      ),
    );
  }
}

/// Search with no connection: the offline banner, then "Search needs a
/// connection" (V2SearchOffline). What is typed stays in the field, and
/// the search goes out when the phone is back online.
class SearchOffline extends StatelessWidget {
  const SearchOffline({super.key});

  @override
  Widget build(BuildContext context) {
    final strings = AppLocalizations.of(context);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      mainAxisSize: MainAxisSize.min,
      children: [
        const OfflineBanner.offline(),
        const SizedBox(height: AppSpacing.space2),
        _SearchWords(
          top: SearchAmounts.offlineTop,
          title: strings.searchOfflineTitle,
          body: strings.searchOfflineBody,
        ),
      ],
    );
  }
}

/// The search didn't load: "That search didn’t load" and Try again
/// (V2SearchFailed). What is typed stays in the field.
class SearchFailed extends StatelessWidget {
  const SearchFailed({super.key, required this.onRetry});

  final VoidCallback onRetry;

  @override
  Widget build(BuildContext context) {
    final strings = AppLocalizations.of(context);
    return _SearchWords(
      top: SearchAmounts.nothingTop,
      title: strings.searchFailedTitle,
      body: strings.searchFailedBody,
      below: Padding(
        padding: const EdgeInsets.only(top: AppSpacing.space3),
        child: AppButton(
          label: strings.searchFailedRetry,
          size: AppButtonSize.medium,
          onPressed: onRetry,
        ),
      ),
    );
  }
}

/// A title in `title-2` over a line in `callout`, centred, [top] under
/// the field, with `space-6` each side.
class _SearchWords extends StatelessWidget {
  const _SearchWords({
    required this.top,
    required this.title,
    required this.body,
    this.above,
    this.below,
  });

  final double top;
  final String title;
  final String body;
  final Widget? above;
  final Widget? below;

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    return Padding(
      padding: EdgeInsets.only(
        top: top,
        left: AppSpacing.space6,
        right: AppSpacing.space6,
      ),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        spacing: AppSpacing.space2,
        children: [
          ?above,
          Semantics(
            header: true,
            // What came of the search, said as it comes.
            liveRegion: true,
            child: Text(
              title,
              textAlign: TextAlign.center,
              style: AppTextStyles.title2.copyWith(color: c.text),
            ),
          ),
          Text(
            body,
            textAlign: TextAlign.center,
            style: AppTextStyles.callout.copyWith(color: c.textMuted),
          ),
          ?below,
        ],
      ),
    );
  }
}
