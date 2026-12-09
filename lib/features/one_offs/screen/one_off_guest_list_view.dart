import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../../core/auth/auth_providers.dart';
import '../../../core/clock/clock_provider.dart';
import '../../../core/clock/phone_today.dart';
import '../../../core/clock/time_zone_provider.dart';
import '../../../core/connectivity/connectivity_providers.dart';
import '../../../core/state/while_shown.dart';
import '../../../core/widgets/widgets.dart';
import '../../../l10n/generated/app_localizations.dart';
import '../../event/guests_page.dart';
import '../../event/guests_skeleton.dart';
import '../../events/events_providers.dart';
import '../../events/live_answers.dart';
import '../guests/guest_link_card.dart';
import '../guests/remove_guest_flow.dart';
import '../one_off_guest_list.dart';
import '../one_offs_providers.dart';
import 'one_off_top_bar.dart';

/// Who's coming to a one-off, as its Guests tab lists them (V2OneOffGuests,
/// Sprint 17): "Guests" in `title-1`, the counts, then No reply yet, Going,
/// Maybe and Can't go, everyone on it from `event_people`, guests from the
/// link included (`GuestsPage`). Nobody is nudged from here.
///
/// Answers are heard live while it shows, and the list is read again when
/// one lands. Its first load shows the guest list's skeleton, and a failed
/// one the error state with Try again. Pull down to read it again.
///
/// Its host ([hosting]) gets the invite link card under the counts
/// (V2OneOffHostGuests, `GuestLinkCard`), and taps a guest to remove them
/// (V2GuestRemove). Offline, the banner says changes wait, and sharing and
/// a new link are off.
class OneOffGuestListView extends ConsumerWidget {
  const OneOffGuestListView({
    super.key,
    required this.eventId,
    this.hosting = false,
  });

  final String eventId;
  final bool hosting;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final strings = AppLocalizations.of(context);
    final personId = ref.watch(currentPersonProvider)?.id;
    final detail = ref.watch(eventDetailProvider(eventId));
    final people = ref.watch(eventPeopleProvider(eventId));
    final zone = ref.watch(phoneTimeZoneProvider);
    final today = PhoneToday.of(ref.watch(clockProvider), zone).day;
    final online = ref.watch(isOnlineProvider).value ?? true;
    // An answer heard live reads the people again.
    ref.listen(eventDetailProvider(eventId), (before, after) {
      if (before?.value != null && after.value != before?.value) {
        ref.invalidate(eventPeopleProvider(eventId));
      }
    });
    final failed =
        (detail.hasError && !detail.hasValue) ||
        (people.hasError && !people.hasValue);
    return WhileShown(
      listen: liveEventAnswersProvider(eventId),
      child: AppScreen(
        topBar: const OneOffTopBar(),
        body: OfflineStrip(
          offline: hosting && !online,
          waiting: strings.guestsOfflineDetail,
          child: LoadView(
            hasContent: detail.hasValue && people.hasValue && personId != null,
            failed: failed,
            working: detail.isLoading || people.isLoading,
            onRefresh: () => Future.wait([
              ref.refresh(eventDetailProvider(eventId).future),
              ref.refresh(eventPeopleProvider(eventId).future),
            ]),
            content: (context) {
              final event = detail.requireValue.event;
              return GuestsPage(
                title: strings.oneOffGuestsTitle,
                list: oneOffGuestList(
                  event: event,
                  people: people.requireValue,
                  personId: personId!,
                  today: today,
                  zone: zone,
                ),
                onStale: () => ref.invalidate(eventPeopleProvider(eventId)),
                top: hosting
                    ? GuestLinkCard(
                        eventId: eventId,
                        title: event.title,
                        online: online,
                      )
                    : null,
                onRemove: hosting && online
                    ? (row) => removeGuest(
                        context,
                        eventId: eventId,
                        eventTitle: event.title,
                        row: row,
                      )
                    : null,
              );
            },
            loading: (context) => const GuestsSkeleton(),
            failure: (context, {required onRetry, required retrying}) =>
                AppCenteredBody(
                  child: ErrorState(
                    title: strings.oneOffGuestsLoadFailedTitle,
                    message: strings.oneOffGuestsLoadFailedMessage,
                    retrying: retrying,
                    onRetry: onRetry,
                  ),
                ),
            onRetry: () {
              if (!detail.hasValue) {
                ref.invalidate(eventDetailProvider(eventId));
              }
              if (!people.hasValue) {
                ref.invalidate(eventPeopleProvider(eventId));
              }
            },
          ),
        ),
      ),
    );
  }
}
