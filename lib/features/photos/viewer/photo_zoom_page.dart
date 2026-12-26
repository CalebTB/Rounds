import 'package:material_ui/material_ui.dart';

import '../../../core/theme/photo_open_amounts.dart';
import '../../../core/theme/theme.dart';
import '../../../core/widgets/widgets.dart';
import '../data/event_photo.dart';
import 'photo_picture.dart';

/// One photo of the open photo's pages (V2PhotoOpen, V2PhotoWide,
/// V2PhotoZoom): the whole photo, as wide as the screen or as tall as the
/// room between the bars ([room]), whichever comes first: where
/// `PhotoRest.box` says it is.
///
/// A pinch zooms it, up to `pinchMost`, and a drag then moves it; zoomed,
/// it may cover the whole screen. A double tap zooms in where it was
/// tapped and back out, on `easeSettle` in `durationBase` (Motion 53,
/// Zoom); with Reduce Motion on it is there at once. One tap is
/// [onTap]'s. [onZoomed] hears it go in and come back out. A page that is
/// no longer [current] goes back to its full view.
class PhotoZoomPage extends StatefulWidget {
  const PhotoZoomPage({
    super.key,
    required this.photo,
    required this.room,
    required this.current,
    required this.label,
    required this.onTap,
    required this.onZoomed,
  });

  final EventPhoto photo;

  /// The room the bars over the photo take, top and bottom.
  final EdgeInsets room;
  final bool current;

  /// What a screen reader says for the photo.
  final String label;
  final VoidCallback onTap;
  final ValueChanged<bool> onZoomed;

  @override
  State<PhotoZoomPage> createState() => _PhotoZoomPageState();
}

class _PhotoZoomPageState extends State<PhotoZoomPage>
    with SingleTickerProviderStateMixin {
  final _zoom = TransformationController();
  late final AnimationController _move = AnimationController(
    vsync: this,
    animationBehavior: ReduceMotion.behavior,
    duration: AppDurations.durationBase,
  )..addListener(_moved);

  Matrix4Tween? _way;
  Offset _tappedAt = Offset.zero;
  bool _zoomed = false;

  @override
  void initState() {
    super.initState();
    _zoom.addListener(_read);
  }

  @override
  void didUpdateWidget(PhotoZoomPage old) {
    super.didUpdateWidget(old);
    if (old.current && !widget.current && _zoomed) {
      // After this frame: the page that takes over is being built now.
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (!mounted) return;
        _move.stop();
        _zoom.value = Matrix4.identity();
      });
    }
  }

  @override
  void dispose() {
    _move.dispose();
    _zoom.dispose();
    super.dispose();
  }

  void _read() {
    final zoomed =
        _zoom.value.getMaxScaleOnAxis() > PhotoOpenAmounts.zoomedPast;
    if (zoomed == _zoomed) return;
    setState(() => _zoomed = zoomed);
    widget.onZoomed(zoomed);
  }

  void _moved() {
    final way = _way;
    if (way == null) return;
    _zoom.value = way.transform(AppEasing.easeSettle.transform(_move.value));
  }

  void _doubleTap() {
    const scale = PhotoOpenAmounts.tapZoom;
    final to = _zoomed
        ? Matrix4.identity()
        : (Matrix4.identity()
            ..translateByDouble(
              -_tappedAt.dx * (scale - 1),
              -_tappedAt.dy * (scale - 1),
              0,
              1,
            )
            ..scaleByDouble(scale, scale, 1, 1));
    if (ReduceMotion.isOn(context)) {
      _zoom.value = to;
      return;
    }
    _way = Matrix4Tween(begin: _zoom.value, end: to);
    _move.forward(from: 0);
  }

  @override
  Widget build(BuildContext context) {
    final photo = widget.photo;
    return GestureDetector(
      behavior: HitTestBehavior.opaque,
      onTap: widget.onTap,
      onDoubleTapDown: (details) => _tappedAt = details.localPosition,
      onDoubleTap: _doubleTap,
      child: InteractiveViewer(
        transformationController: _zoom,
        minScale: 1,
        maxScale: PhotoOpenAmounts.pinchMost,
        panEnabled: _zoomed,
        clipBehavior: Clip.none,
        onInteractionStart: (_) => _move.stop(),
        child: Padding(
          padding: widget.room,
          child: Center(
            child: AspectRatio(
              aspectRatio: photo.width / photo.height,
              child: Semantics(
                image: true,
                label: widget.label,
                child: PhotoPicture(photo: photo),
              ),
            ),
          ),
        ),
      ),
    );
  }
}
