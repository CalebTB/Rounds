import 'package:material_ui/material_ui.dart';

/// What a past event's Photos page shows in a group that has never had
/// Rounds+ (V2PhotosLocked). The event's Photos page (photos-1 Part B)
/// places it under the switch. Empty until Part E builds it.
class PhotosLockedPage extends StatelessWidget {
  const PhotosLockedPage({super.key, required this.groupId});

  /// Whose Rounds+ it offers.
  final String groupId;

  @override
  Widget build(BuildContext context) => const SizedBox.shrink();
}
