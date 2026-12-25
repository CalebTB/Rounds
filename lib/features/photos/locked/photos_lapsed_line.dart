import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:intl/intl.dart';
import 'package:material_ui/material_ui.dart';

import '../../../core/clock/clock_provider.dart';
import '../../../core/clock/phone_time_zone.dart';
import '../../../core/clock/phone_today.dart';
import '../../../core/clock/time_zone_provider.dart';
import '../../../core/theme/theme.dart';
import '../../../core/widgets/widgets.dart';
import '../../../l10n/generated/app_localizations.dart';
import 'open_rounds_plus.dart';

/// The line over photos once a group's Rounds+ has ended (V2PhotosLapsed,
/// V2AlbumLapsed): "Rounds+ ended on Mar 3", that every photo can still be
/// seen and saved, and Renew. The day is the one the phone's calendar read
/// when it ended, with its year once that isn't this year.
///
/// The event's Photos page (photos-1 Part B) and the album (Part D) place
/// it over their photos while `photosPassProvider` says lapsed, and leave
/// the space under it: `space-4` on the Photos page, `space-3` in the
/// album. It takes the width it is given. Renew goes under the words once
/// they wouldn't fit beside it, at the largest text.
class PhotosLapsedLine extends ConsumerWidget {
  const PhotosLapsedLine({
    super.key,
    required this.groupId,
    required this.endedAt,
  });

  /// Whose Rounds+ it offers to renew.
  final String groupId;

  /// When it ended (`PhotosPass.endedAt`). Null reads "Rounds+ ended".
  final DateTime? endedAt;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final c = context.colors;
    final strings = AppLocalizations.of(context);
    final ended = endedAt;
    final String title;
    if (ended == null) {
      title = strings.photosLockedEnded;
    } else {
      final zone = ref.watch(phoneTimeZoneProvider);
      final day = zone.dayOf(ended);
      final today = PhoneToday.of(ref.watch(clockProvider), zone).day;
      final locale = Localizations.localeOf(context).toString();
      // The year too once it isn't this one: photos are kept for years.
      final format = day.year == today.year
          ? DateFormat.MMMd(locale)
          : DateFormat.yMMMd(locale);
      title = strings.photosLockedEndedOn(format.format(day.toDateTime()));
    }
    return DecoratedBox(
      decoration: BoxDecoration(
        color: c.sunnyTint,
        borderRadius: BorderRadius.circular(AppRadii.radiusSm),
      ),
      child: Padding(
        padding: const EdgeInsets.all(AppSpacing.space3),
        child: TextAndEnd(
          text: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            mainAxisSize: MainAxisSize.min,
            children: [
              Text(
                title,
                style: AppTextStyles.calloutStrong.copyWith(color: c.sunnyInk),
              ),
              Text(
                strings.photosLockedEndedKept,
                style: AppTextStyles.footnote.copyWith(color: c.sunnyInk),
              ),
            ],
          ),
          end: AppButton(
            label: strings.photosLockedRenew,
            size: AppButtonSize.small,
            tone: AppButtonTone.surface,
            onPressed: () => openRoundsPlus(context, ref, groupId),
          ),
        ),
      ),
    );
  }
}
