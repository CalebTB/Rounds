import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../../core/theme/theme.dart';
import '../../../core/widgets/widgets.dart';
import '../data/event_photo_store.dart';
import '../data/photo_reads.dart';
import 'event_covers.dart';

/// An event's cover: the one picture its host picked as its face, on
/// Home's Up next card, on a row of Home and Events, and at the top of
/// the event (V2HomeUpNextCover, V2EventsCovers, V2EventCoverUpcoming).
///
/// It fills whatever box it is given from its own middle, at any shape,
/// with no positioning step (V2CoverFits; Caleb, Dec 25, 2026), on `fill`
/// while it loads. A caller asks first whether to leave room for one
/// (`eventCoverProvider`): with no cover it keeps the last picture it
/// drew, for the room to fold away with, and draws none before that.
///
/// "Picking another cover crossfades the picture in place" (Motion 59):
/// the new one fades in over the old in `durationFast`, once there is
/// something of it to show.
///
/// [small] is the row's: its small copy is enough. [own] is the event's:
/// a new one that failed to go up still shows there, under the words that
/// say so.
class EventCoverPicture extends ConsumerWidget {
  const EventCoverPicture({
    super.key,
    required this.eventId,
    this.small = false,
    this.own = false,
  });

  /// Whose cover it draws.
  final String eventId;
  final bool small;
  final bool own;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final cover = ref.watch(eventCoverProvider(eventId));
    if (!(own ? cover.onEvent : cover.onCards)) {
      return const CoverLayers(layers: []);
    }
    final newOne = cover.uploading || (own && cover.failed);
    final photoId = cover.photoId;
    ImageProvider? picture(String photoId, {required bool small}) => ref
        .watch(
          eventPhotoImageProvider(
            eventPhotoPath(eventId: eventId, photoId: photoId, small: small),
          ),
        )
        .value;
    final preview = newOne ? cover.uploadPreview : cover.photoPreview;
    return CoverLayers(
      layers: {
        if (preview != null) MemoryImage(preview),
        // Under one that is still being made smaller, the one before it.
        if (photoId != null && (!newOne || preview == null)) ...[
          ?picture(photoId, small: true),
          if (!small) ?picture(photoId, small: false),
        ],
      }.toList(),
    );
  }
}

/// Pictures over each other, each filling the box from its middle, on
/// `fill`: one that wasn't there before fades in over the rest in
/// `durationFast`, and the ones no longer asked for go once it covers
/// them. So a picture sharpens, or changes for another, with no gap.
class CoverLayers extends StatefulWidget {
  const CoverLayers({super.key, required this.layers});

  /// Bottom to top, each once.
  final List<ImageProvider> layers;

  @override
  State<CoverLayers> createState() => _CoverLayersState();
}

class _CoverLayersState extends State<CoverLayers> {
  late final _first = widget.layers.toSet();
  late List<ImageProvider> _shown = widget.layers;

  @override
  void didUpdateWidget(CoverLayers old) {
    super.didUpdateWidget(old);
    final asked = widget.layers;
    if (asked.isEmpty) return;
    _shown = [
      for (final layer in _shown)
        if (!asked.contains(layer)) layer,
      ...asked,
    ];
  }

  /// [layer] covers what is under it: the ones no longer asked for go.
  void _covers(ImageProvider layer) {
    if (!mounted || !widget.layers.contains(layer)) return;
    if (_shown.length == widget.layers.length) return;
    setState(() => _shown = widget.layers);
  }

  @override
  Widget build(BuildContext context) {
    // The first ones, already loaded, are there from the start.
    final first = _first;
    return ExcludeSemantics(
      child: ColoredBox(
        color: context.colors.fill,
        child: Stack(
          fit: StackFit.expand,
          children: [
            for (final layer in _shown)
              _Layer(
                key: ValueKey(layer),
                image: layer,
                atOnce: first.contains(layer),
                onCovers: () => _covers(layer),
              ),
          ],
        ),
      ),
    );
  }
}

class _Layer extends StatefulWidget {
  const _Layer({
    super.key,
    required this.image,
    required this.atOnce,
    required this.onCovers,
  });

  final ImageProvider image;

  /// Whether it skips its fade when it is loaded already.
  final bool atOnce;

  /// Told once it covers what is under it.
  final VoidCallback onCovers;

  @override
  State<_Layer> createState() => _LayerState();
}

class _LayerState extends State<_Layer> with SingleTickerProviderStateMixin {
  static const _plan = MotionPlan.fade;

  late final AnimationController _in =
      AnimationController(
        vsync: this,
        duration: _plan.duration,
        animationBehavior: ReduceMotion.behavior,
      )..addStatusListener((status) {
        if (status.isCompleted) widget.onCovers();
      });
  late final _shown = _in.drive(CurveTween(curve: _plan.curve));
  bool _started = false;

  /// There is something of it to draw: it comes in after this frame.
  void _ready({required bool atOnce}) {
    if (_started) return;
    _started = true;
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted) return;
      if (atOnce) {
        _in.value = 1;
      } else {
        _in.forward();
      }
    });
  }

  @override
  void dispose() {
    _in.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => Image(
    image: widget.image,
    fit: BoxFit.cover,
    gaplessPlayback: true,
    excludeFromSemantics: true,
    frameBuilder: (context, child, frame, synchronous) {
      final atOnce = synchronous && widget.atOnce;
      if (frame != null || synchronous) _ready(atOnce: atOnce);
      return atOnce ? child : FadeTransition(opacity: _shown, child: child);
    },
    errorBuilder: (context, error, stack) => const SizedBox.shrink(),
  );
}
