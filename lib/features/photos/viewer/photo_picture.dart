import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../data/event_photo.dart';
import '../data/photo_reads.dart';

/// A photo filling the box it is given from its middle: its small copy,
/// which the tile it opened from already has, under the photo itself once
/// that has loaded. In a box of the photo's own shape it is the whole
/// photo; in a tile's square it is what the tile shows.
class PhotoPicture extends ConsumerWidget {
  const PhotoPicture({super.key, required this.photo});

  final EventPhoto photo;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final small = ref.watch(eventPhotoImageProvider(photo.smallPath)).value;
    final full = ref.watch(eventPhotoImageProvider(photo.path)).value;
    return Stack(
      fit: StackFit.expand,
      children: [
        if (small != null) _Filling(small),
        if (full != null) _Filling(full),
      ],
    );
  }
}

class _Filling extends StatelessWidget {
  const _Filling(this.image);

  final ImageProvider image;

  @override
  Widget build(BuildContext context) => Image(
    image: image,
    fit: BoxFit.cover,
    gaplessPlayback: true,
    excludeFromSemantics: true,
    errorBuilder: (context, error, stack) => const SizedBox.shrink(),
  );
}
