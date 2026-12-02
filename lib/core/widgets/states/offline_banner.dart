import 'package:material_ui/material_ui.dart';

import '../../../l10n/generated/app_localizations.dart';
import '../../theme/theme.dart';
import '../icons/app_icon.dart';
import '../icons/app_icons.dart';
import '../layout/text_and_end.dart';

/// The quiet strip under the top bar while the phone has no connection
/// (OfflineBanner README): `sunny-tint`, `radius-md`, `space-3` by
/// `space-4` padding, an `icon-sm` icon in `sunny-ink`, a `callout-strong`
/// title and a `footnote` line. Back online it turns `mint-tint`.
///
/// Not tappable, no close button, announced once. The screen places it
/// `space-2` under the top bar. Its slide (Motion 15) comes with the
/// screens that use it, in Sprint 2.
class OfflineBanner extends StatelessWidget {
  /// "You're offline", with when the content was saved, or what will send
  /// when the connection returns ([waiting], such as "Your RSVP will send
  /// when you're back."). On a tab root, [oneLine] puts "Saved at 4:12 PM"
  /// at the right end instead; on a screen that sends later, as chat does
  /// (MvpChatOffline: "You're offline · Messages send later"), it puts
  /// [waiting] there, under the title once a word of it wouldn't fit
  /// beside it (`TextAndEnd`).
  const OfflineBanner.offline({
    super.key,
    this.savedAt,
    this.waiting,
    this.oneLine = false,
  }) : backOnline = false;

  /// "Back online", for the 2 seconds the screen refreshes.
  const OfflineBanner.backOnline({super.key})
    : backOnline = true,
      savedAt = null,
      waiting = null,
      oneLine = false;

  final bool backOnline;
  final DateTime? savedAt;
  final String? waiting;
  final bool oneLine;

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    final words = AppLocalizations.of(context);
    final ink = backOnline ? c.mintInk : c.sunnyInk;
    final title = Text(
      backOnline ? words.offlineBannerBackOnline : words.offlineBannerTitle,
      style: AppTextStyles.calloutStrong.copyWith(
        color: backOnline ? c.mintInk : c.text,
      ),
    );
    final time = _time(context);
    final detailStyle = AppTextStyles.footnote.copyWith(color: c.textMuted);
    final detail =
        waiting ?? (time == null ? null : words.offlineBannerSavedAt(time));

    final Widget body;
    final waitingLine = waiting;
    if (oneLine && time == null && waitingLine != null) {
      body = TextAndEnd(
        text: title,
        end: Text(waitingLine, style: detailStyle),
        endMaxShare: null,
      );
    } else if (oneLine && time != null) {
      body = Row(
        spacing: AppSpacing.space3,
        children: [
          Expanded(child: title),
          Flexible(
            child: Text(
              words.offlineBannerSavedAtShort(time),
              textAlign: TextAlign.end,
              style: detailStyle,
            ),
          ),
        ],
      );
    } else {
      body = Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        mainAxisSize: MainAxisSize.min,
        children: [
          title,
          if (detail != null) Text(detail, style: detailStyle),
        ],
      );
    }

    return Semantics(
      container: true,
      liveRegion: true,
      child: DecoratedBox(
        decoration: BoxDecoration(
          color: backOnline ? c.mintTint : c.sunnyTint,
          borderRadius: BorderRadius.circular(AppRadii.radiusMd),
        ),
        child: Padding(
          padding: const EdgeInsets.symmetric(
            vertical: AppSpacing.space3,
            horizontal: AppSpacing.space4,
          ),
          child: Row(
            spacing: AppSpacing.space3,
            children: [
              AppIcon(
                backOnline ? AppIcons.check : AppIcons.offline,
                color: ink,
                size: AppSizes.iconSm,
              ),
              Expanded(child: body),
            ],
          ),
        ),
      ),
    );
  }

  String? _time(BuildContext context) {
    final saved = savedAt;
    if (saved == null) return null;
    return MaterialLocalizations.of(context).formatTimeOfDay(
      TimeOfDay.fromDateTime(saved),
      alwaysUse24HourFormat: MediaQuery.alwaysUse24HourFormatOf(context),
    );
  }
}
