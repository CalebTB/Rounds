import 'package:material_ui/material_ui.dart';

import '../../core/theme/theme.dart';
import '../../core/widgets/widgets.dart';
import '../../l10n/generated/app_localizations.dart';
import 'event_view.dart';

/// The banner on a cancelled event's page (MvpEventCancelled): on `fill`,
/// `radius-md` corners, `space-3` by `space-4` in, a `text-muted` × and,
/// `space-3` after it, who cancelled it in `callout-strong`: "Jordan
/// cancelled this event", "You cancelled this event" for its host, or
/// "This event was cancelled" once the host has left the group. Under it,
/// in `footnote` and `text-muted`, "Everyone who replied has been told.",
/// held back until pushes told them (Sprint 6; Sprint 5, decision 5).
///
/// A screen reader hears it as a status.
class CancelledBanner extends StatelessWidget {
  const CancelledBanner({super.key, required this.view});

  final EventView view;

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    final strings = AppLocalizations.of(context);
    final host = view.host;
    final words = view.hosting
        ? strings.eventCancelledBannerYou
        : host == null
        ? strings.eventCancelledBannerNoHost
        : strings.eventCancelledBanner(host.firstName);
    return Semantics(
      liveRegion: true,
      container: true,
      child: DecoratedBox(
        decoration: BoxDecoration(
          color: c.fill,
          borderRadius: BorderRadius.circular(AppRadii.radiusMd),
        ),
        child: Padding(
          padding: const EdgeInsets.symmetric(
            horizontal: AppSpacing.space4,
            vertical: AppSpacing.space3,
          ),
          child: Row(
            spacing: AppSpacing.space3,
            children: [
              AppIcon(
                AppIcons.close,
                size: AppSizes.iconSm,
                color: c.textMuted,
              ),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Text(
                      words,
                      style: AppTextStyles.calloutStrong.copyWith(
                        color: c.text,
                      ),
                    ),
                    Text(
                      strings.eventCancelledTold,
                      style: AppTextStyles.footnote.copyWith(
                        color: c.textMuted,
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
