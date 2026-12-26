import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../../core/theme/theme.dart';
import '../data/event_photo.dart';
import '../data/photo_reads.dart';
import 'photo_places.dart';
import 'photo_tile.dart';

/// A [PhotoTile] of a photo on an event: finds its small copy, and tells
/// the [PhotoPlacesScope] round it where it is, for Motion 53.
class EventPhotoTile extends ConsumerStatefulWidget {
  const EventPhotoTile({
    super.key,
    required this.photo,
    this.radius = AppRadii.radiusXs,
    this.over,
    this.onTap,
    this.semanticLabel,
  });

  final EventPhoto photo;
  final double radius;
  final Widget? over;

  /// Given the tile's own context, as `openPhoto` wants it.
  final void Function(BuildContext tile)? onTap;
  final String? semanticLabel;

  @override
  ConsumerState<EventPhotoTile> createState() => _EventPhotoTileState();
}

class _EventPhotoTileState extends ConsumerState<EventPhotoTile> {
  PhotoPlaces? _places;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    _places?.drop(widget.photo.id, context);
    _places = PhotoPlacesScope.maybeOf(context)?..put(widget.photo.id, context);
  }

  @override
  void didUpdateWidget(EventPhotoTile old) {
    super.didUpdateWidget(old);
    if (old.photo.id == widget.photo.id) return;
    _places
      ?..drop(old.photo.id, context)
      ..put(widget.photo.id, context);
  }

  @override
  void dispose() {
    _places?.drop(widget.photo.id, context);
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final onTap = widget.onTap;
    return PhotoTile(
      image: ref.watch(eventPhotoImageProvider(widget.photo.smallPath)).value,
      radius: widget.radius,
      over: widget.over,
      semanticLabel: widget.semanticLabel,
      onTap: onTap == null ? null : () => onTap(context),
    );
  }
}
