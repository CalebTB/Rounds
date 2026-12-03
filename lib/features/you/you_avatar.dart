import 'package:material_ui/material_ui.dart';

import '../../core/widgets/widgets.dart';

/// Your `avatar-lg` circle on Your profile and Edit profile: your saved
/// photo through `AppAvatar`'s own look-up, and your initial on your
/// colour while it loads, when you have none, or when it can't be read.
///
/// [photo] shows in its place, as Edit profile's newly picked one; with
/// [noPhoto], as after Remove photo, the initial shows.
class YouAvatar extends StatelessWidget {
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
  Widget build(BuildContext context) => AppAvatar(
    name: name,
    color: color,
    size: AvatarSize.lg,
    photo: photo,
    personId: noPhoto ? null : personId,
  );
}
