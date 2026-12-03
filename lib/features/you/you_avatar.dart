import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../core/photos/photo_providers.dart';
import '../../core/state/no_retry.dart';
import '../../core/widgets/widgets.dart';

/// A link to [personId]'s saved photo, or null when they have none.
final _photoLinkProvider = FutureProvider.autoDispose.family<Uri?, String>((
  ref,
  personId,
) async {
  final paths = await ref.watch(profilePhotoPathsProvider.future);
  final path = paths[personId];
  if (path == null) return null;
  return ref.watch(profilePhotoStoreProvider).link(path);
}, retry: noAutomaticRetry);

/// Your `avatar-lg` circle on Your profile and Edit profile: your saved
/// photo once its link is in, and your initial on your colour until then,
/// when you have none, or when it can't be read.
///
/// [photo] shows in its place, as Edit profile's newly picked one; with
/// [noPhoto], as after Remove photo, the initial shows.
///
/// The one place these two screens fetch your photo, so it can hand over
/// to `AppAvatar`'s own once that reads photos by person.
class YouAvatar extends ConsumerWidget {
  const YouAvatar({
    super.key,
    required this.personId,
    required this.name,
    required this.color,
    this.photo,
    this.noPhoto = false,
  });

  final String personId;
  final String name;
  final AvatarColor color;
  final ImageProvider? photo;
  final bool noPhoto;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final link = noPhoto || photo != null
        ? null
        : ref.watch(_photoLinkProvider(personId)).value;
    return AppAvatar(
      name: name,
      color: color,
      size: AvatarSize.lg,
      photo: photo ?? (link == null ? null : NetworkImage(link.toString())),
    );
  }
}
