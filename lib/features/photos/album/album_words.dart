import '../../../core/clock/phone_time_zone.dart';
import '../../../l10n/generated/app_localizations.dart';
import '../data/photo_album.dart';

/// The album's own wording.
extension AlbumWords on AppLocalizations {
  /// The line under the album's title: the group's name, and how much the
  /// album holds once it holds something (V2Album, V2AlbumEmpty). Null
  /// while there is neither to say.
  String? albumSubtitle({required String? groupName, PhotoAlbum? album}) {
    final counts = album == null || album.events.isEmpty
        ? null
        : albumCounts(album);
    if (groupName == null) return counts;
    return counts == null ? groupName : photosAlbumSubtitle(groupName, counts);
  }

  /// "85 photos from 4 events", or "No photos yet" (V2AlbumManage).
  String albumCounts(PhotoAlbum album) => album.events.isEmpty
      ? photosAlbumNone
      : photosAlbumCounts(album.photoCount, album.events.length);

  /// Under an event's name: "Sat, Jan 16 · 12 photos", or the count alone
  /// while its day is still being picked (V2Album).
  String albumEventLine(AlbumEvent event, PhoneTimeZone zone) {
    final day = event.start?.dayIn(zone);
    return day == null
        ? photosAlbumPhotoCount(event.photoCount)
        : photosAlbumEventLine(day.toDateTime(), event.photoCount);
  }
}
