import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import '../../../core/clock/time_zone_provider.dart';
import '../../../core/navigation/app_routes.dart';
import '../../../core/state/while_shown.dart';
import '../../../core/widgets/widgets.dart';
import '../../../l10n/generated/app_localizations.dart';
import '../../events/events_providers.dart';
import '../data/event_photo.dart';
import '../data/photo_reads.dart';
import '../event/event_photos_states.dart';
import '../shared/photo_places.dart';
import '../viewer/photo_people.dart';
import 'collage_maker.dart';
import 'collage_words.dart';

/// Making a collage of an event's photos to share (V2CollagePick on):
/// opened from the Collage button over a past event's photos. It reads the
/// event and its photos, keeps them current while it is open, and hands
/// them to [CollageMaker]. Nothing is kept: closing it drops the picks.
class CollageScreen extends ConsumerWidget {
  const CollageScreen({super.key, required this.eventId});

  final String eventId;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final strings = AppLocalizations.of(context);
    final photos = ref.watch(eventPhotosProvider(eventId));
    final detail = ref.watch(eventDetailProvider(eventId));
    final people = PhotoPeople.watch(ref, eventId);
    final event = detail.value?.event;
    final all = photos.value;

    void close() =>
        context.canPop() ? context.pop() : context.go(AppRoutes.home);
    Widget waiting(Widget body) => AppScreen(
      topBar: AppTopBar.form(title: strings.collageTitle, onCancel: close),
      body: body,
    );

    return Scaffold(
      body: WhileShown(
        listen: liveEventPhotosProvider(eventId),
        child: LoadView(
          hasContent: all != null && event != null,
          failed:
              (all == null && photos.hasError && !photos.isLoading) ||
              (event == null && detail.hasError && !detail.isLoading),
          working:
              (all == null && photos.isLoading) ||
              (event == null && detail.isLoading),
          onRetry: () {
            if (all == null) ref.invalidate(eventPhotosProvider(eventId));
            if (event == null) ref.invalidate(eventDetailProvider(eventId));
          },
          loading: (context) =>
              waiting(const SingleChildScrollView(child: EventPhotosLoading())),
          failure: (context, {required onRetry, required retrying}) => waiting(
            AppCenteredBody(
              child: EventPhotosError(onRetry: onRetry, retrying: retrying),
            ),
          ),
          content: (context) => all!.isEmpty
              ? waiting(
                  const AppCenteredBody(
                    child: EventPhotosEmpty(past: true, onAdd: null),
                  ),
                )
              : PhotoPlacesScope(
                  child: CollageMaker(
                    photos: all,
                    words: strings.collageWordsOf(
                      event!,
                      ref.watch(phoneTimeZoneProvider),
                    ),
                    labelOf: (photo) => _labelOf(strings, people, photo),
                    onCancel: close,
                  ),
                ),
        ),
      ),
    );
  }

  static String _labelOf(
    AppLocalizations strings,
    PhotoPeople people,
    EventPhoto photo,
  ) {
    if (people.isMine(photo)) return strings.photosEventPhotoYours;
    final name = people.nameOf(photo);
    return name == null
        ? strings.photosEventPhotoSomeone
        : strings.photosEventPhoto(name);
  }
}
