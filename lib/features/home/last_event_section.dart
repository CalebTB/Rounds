import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../core/clock/clock_provider.dart';
import '../../core/clock/freshness.dart';
import '../../core/clock/phone_today.dart';
import '../../core/clock/time_zone_provider.dart';
import '../../core/navigation/app_routes.dart';
import '../../core/widgets/widgets.dart';
import '../../l10n/generated/app_localizations.dart';
import '../crew/crew_group.dart';
import '../events/event_card_opener.dart';
import '../events/event_navigation.dart';
import '../events/events_providers.dart';
import '../events/going_members.dart';
import '../events/past_event_card.dart';
import '../photos/cover/event_photo_counts.dart';
import 'last_event.dart';

/// Last weekend on Home (V2HomeCover): the group's last event for a week
/// after it, between Up next and Coming up, with its cover, "8 went · 18
/// photos", and See photos, which opens it on its Photos page.
///
/// Only in a group with Rounds+ whose last event has photos; in any other
/// nothing stands in its place (Decided 16). Nothing does while it loads
/// or when a read fails either, and it opens and folds as it comes and
/// goes (`HeldUnfold`).
class LastEventSection extends ConsumerWidget {
  const LastEventSection({super.key, required this.crew});

  final CrewGroup crew;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final strings = AppLocalizations.of(context);
    ref.listen(freshnessProvider, (_, _) {
      ref.invalidate(pastEventsProvider(crew.id));
      refreshEventPhotoCounts(ref, crew.id);
    });
    final counts = ref.watch(eventPhotoCountsProvider(crew.id));
    final clock = ref.watch(clockProvider);
    // A group with no photos to show asks for nothing else.
    final last = counts.isEmpty
        ? null
        : lastEventOf(
            ref.watch(pastEventsProvider(crew.id)).value ?? const [],
            clock.now(),
          );
    final photos = counts[last?.event.id] ?? 0;
    if (last == null || photos == 0) {
      return const HeldUnfold(open: false, child: SizedBox.shrink());
    }
    final zone = ref.watch(phoneTimeZoneProvider);
    final today = PhoneToday.of(clock, zone).day;
    return HeldUnfold(
      open: true,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          AppSectionHeading(
            lastEventHeading(
              strings,
              day: last.event.datedStart.dayIn(zone),
              today: today,
            ),
            linkLabel: strings.eventCoverSeePhotos,
            onLink: () => openEventPhotos(
              context,
              tabRoot: AppRoutes.home,
              eventId: last.event.id,
            ),
          ),
          EventCardOpener(
            tabRoot: AppRoutes.home,
            eventId: last.event.id,
            card: (context, open) => PastEventCard(
              summary: last,
              today: today,
              zone: zone,
              went: goingHeadcount(last, crew),
              photos: photos,
              onOpen: open,
            ),
          ),
        ],
      ),
    );
  }
}
