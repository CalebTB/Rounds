import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../../core/auth/auth_providers.dart';
import '../../../core/state/while_shown.dart';
import '../../../core/widgets/widgets.dart';
import '../../../l10n/generated/app_localizations.dart';
import '../../event/guests_page.dart';
import '../../event/guests_skeleton.dart';
import '../../events/events_providers.dart';
import '../../events/live_answers.dart';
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
class OneOffGuestListView extends ConsumerWidget {
  const OneOffGuestListView({super.key, required this.eventId});

  final String eventId;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final strings = AppLocalizations.of(context);
    final personId = ref.watch(currentPersonProvider)?.id;
    final detail = ref.watch(eventDetailProvider(eventId));
    final people = ref.watch(eventPeopleProvider(eventId));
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
        body: LoadView(
          hasContent: detail.hasValue && people.hasValue && personId != null,
          failed: failed,
          working: detail.isLoading || people.isLoading,
          onRefresh: () => Future.wait([
            ref.refresh(eventDetailProvider(eventId).future),
            ref.refresh(eventPeopleProvider(eventId).future),
          ]),
          content: (context) => GuestsPage(
            title: strings.oneOffGuestsTitle,
            list: oneOffGuestList(
              event: detail.requireValue.event,
              people: people.requireValue,
              personId: personId!,
            ),
            onStale: () => ref.invalidate(eventPeopleProvider(eventId)),
          ),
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
            if (!detail.hasValue) ref.invalidate(eventDetailProvider(eventId));
            if (!people.hasValue) ref.invalidate(eventPeopleProvider(eventId));
          },
        ),
      ),
    );
  }
}
