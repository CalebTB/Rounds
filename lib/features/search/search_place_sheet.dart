import 'dart:async';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../core/clock/clock_provider.dart';
import '../../core/clock/phone_today.dart';
import '../../core/clock/time_zone_provider.dart';
import '../../core/maps/maps_providers.dart';
import '../../core/theme/theme.dart';
import '../../core/widgets/widgets.dart';
import '../../l10n/generated/app_localizations.dart';
import '../event/open_address.dart';
import '../events/events_providers.dart';
import 'search_results.dart';
import 'search_words.dart';

/// Opens a found place's small sheet (V2SearchPlace; plan, Decided 16):
/// Directions, and the latest event there. It answers true when the
/// latest event was tapped, for the page to open it once the sheet has
/// closed.
Future<bool> showSearchPlaceSheet(
  BuildContext context, {
  required FoundPlace place,
}) async {
  final opened = await showAppSheet<bool>(
    context: context,
    title: place.title,
    subtitle: place.line,
    builder: (context) => SearchPlaceSheet(place: place),
  );
  return opened ?? false;
}

/// What a found place's sheet holds under its name and address: the
/// Directions button, when the place has an address to go to, and
/// "Latest here" over the latest event there, which opens it.
class SearchPlaceSheet extends ConsumerWidget {
  const SearchPlaceSheet({super.key, required this.place});

  final FoundPlace place;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final c = context.colors;
    final strings = AppLocalizations.of(context);
    final zone = ref.watch(phoneTimeZoneProvider);
    final today = PhoneToday.of(ref.watch(clockProvider), zone);
    final address = place.address;
    final latest = ref.watch(eventDetailProvider(place.lastEventId));
    final title = latest.value?.event.title;
    final day = place.lastStart?.dayIn(zone);
    final line = strings.searchPlaceLatestLine(
      place.lastStart,
      zone,
      today,
      eventCount: place.eventCount,
      twentyFourHour: MediaQuery.alwaysUse24HourFormatOf(context),
    );
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      mainAxisSize: MainAxisSize.min,
      spacing: AppSpacing.space3,
      children: [
        if (address != null)
          AppButton(
            label: strings.searchPlaceDirections,
            onPressed: () => unawaited(
              openAddress(
                context,
                maps: ref.read(mapsOpenerProvider),
                address: address,
                directions: true,
              ),
            ),
          ),
        // The latest event is left out if it can't be read, as when it
        // was deleted since the search.
        if (!latest.hasError) ...[
          Padding(
            padding: EdgeInsets.only(
              left: AppSpacing.space1,
              right: AppSpacing.space1,
              top: address == null ? 0 : AppSpacing.space2,
            ),
            child: Semantics(
              header: true,
              child: Text(
                strings.searchPlaceLatest.toUpperCase(),
                style: AppTextStyles.overline.copyWith(color: c.textMuted),
              ),
            ),
          ),
          DecoratedBox(
            decoration: BoxDecoration(
              color: c.bg,
              borderRadius: BorderRadius.circular(AppRadii.radiusMd),
            ),
            child: Pressable(
              onTap: title == null
                  ? null
                  : () => Navigator.of(context).pop(true),
              child: Padding(
                padding: const EdgeInsets.all(AppSpacing.space3),
                child: Row(
                  spacing: AppSpacing.space3,
                  children: [
                    if (day != null)
                      DateTile(
                        day: day,
                        today: today.day,
                        state: DateTileState.past,
                      ),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          if (title == null)
                            const SkeletonText(
                              style: AppTextStyles.bodyStrong,
                              widthFactor: SearchAmounts.loadingTitleWidth,
                            )
                          else
                            Text(
                              title,
                              style: AppTextStyles.bodyStrong.copyWith(
                                color: c.text,
                              ),
                            ),
                          if (line != null)
                            Text(
                              line,
                              style: AppTextStyles.footnote.copyWith(
                                color: c.textMuted,
                              ),
                            ),
                        ],
                      ),
                    ),
                    AppIcon(
                      AppIcons.chevronForward,
                      size: AppSizes.iconSm,
                      color: c.text,
                    ),
                  ],
                ),
              ),
            ),
          ),
        ],
      ],
    );
  }
}
