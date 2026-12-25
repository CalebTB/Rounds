import 'package:material_ui/material_ui.dart';

/// The line over photos once a group's Rounds+ has ended (V2PhotosLapsed,
/// V2AlbumLapsed). The event's Photos page (photos-1 Part B) and the album
/// (Part D) place it over their photos while `photosPassProvider` says
/// lapsed, and leave the space under it. Empty until Part E builds it.
class PhotosLapsedLine extends StatelessWidget {
  const PhotosLapsedLine({
    super.key,
    required this.groupId,
    required this.endedAt,
  });

  /// Whose Rounds+ it offers to renew.
  final String groupId;

  /// When it ended (`PhotosPass.endedAt`).
  final DateTime? endedAt;

  @override
  Widget build(BuildContext context) => const SizedBox.shrink();
}
