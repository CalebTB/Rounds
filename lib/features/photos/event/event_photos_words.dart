import '../../../l10n/generated/app_localizations.dart';
import 'event_photo_entries.dart';

/// The words over an event's photos.
extension EventPhotosWords on AppLocalizations {
  /// How many photos from whom (V2PhotosAll, "24 photos from 6 people";
  /// V2PhotosFew, "3 photos from Jordan and Priya", "3 photos from Sam
  /// and you"): one or two people by name, with "you" last, and more as a
  /// number. Someone with no name to show, having left the group, makes
  /// it a number too.
  ///
  /// It counts the photos everyone sees, those of [entries] that are up:
  /// the ones still on their way from this phone aren't photos yet.
  String eventPhotosCount({
    required List<EventPhotoEntry> entries,
    required String personId,
    required String? Function(String personId) nameOf,
  }) {
    var count = 0;
    final people = <String>{};
    for (final entry in entries) {
      if (entry.upload != null) continue;
      count++;
      // One just up from this phone, before it is read back, is yours.
      people.add(entry.photo?.userId ?? personId);
    }
    final yours = people.remove(personId);
    final names = [for (final person in people) nameOf(person)];
    final first = names.elementAtOrNull(0);
    final second = names.elementAtOrNull(1);
    if (people.isEmpty) return photosEventFromYou(count);
    if (people.length == 1 && first != null) {
      return yours
          ? photosEventFromOneAndYou(count, first)
          : photosEventFromOne(count, first);
    }
    if (people.length == 2 && !yours && first != null && second != null) {
      return photosEventFromTwo(count, first, second);
    }
    return photosEventFromPeople(count, people.length + (yours ? 1 : 0));
  }
}
