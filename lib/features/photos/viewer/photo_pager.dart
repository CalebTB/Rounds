import 'package:material_ui/material_ui.dart';

import '../../../core/theme/photo_open_amounts.dart';
import '../data/event_photo.dart';
import 'photo_zoom_page.dart';

/// The open photo's pages: an event's photos side by side, a swipe apart,
/// `pageGap` between one and the next as they slide (Motion 53, Swipe).
/// The swipe follows the finger and settles as the phone's own pages do.
///
/// It shows [index], and says so through [onIndex] when a swipe changes
/// it; given another [index] it is there at once. While a photo is zoomed
/// in a drag moves the photo, so the pages hold still.
class PhotoPager extends StatefulWidget {
  const PhotoPager({
    super.key,
    required this.photos,
    required this.index,
    required this.onIndex,
    required this.room,
    required this.labelOf,
    required this.onTap,
    required this.onZoomed,
  });

  final List<EventPhoto> photos;
  final int index;
  final ValueChanged<int> onIndex;
  final EdgeInsets room;
  final String Function(EventPhoto photo) labelOf;
  final VoidCallback onTap;
  final ValueChanged<bool> onZoomed;

  @override
  State<PhotoPager> createState() => _PhotoPagerState();
}

class _PhotoPagerState extends State<PhotoPager> {
  PageController? _pages;
  double _width = 0;
  bool _zoomed = false;
  bool _placing = false;

  @override
  void didUpdateWidget(PhotoPager old) {
    super.didUpdateWidget(old);
    final pages = _pages;
    if (pages == null || !pages.hasClients) return;
    if (pages.page?.round() == widget.index) return;
    // Its own doing, not a swipe: nobody needs telling.
    _placing = true;
    pages.jumpToPage(widget.index);
    _placing = false;
  }

  @override
  void dispose() {
    _pages?.dispose();
    super.dispose();
  }

  /// Pages a gap wider than the screen, so the photos are a gap apart
  /// while they slide and edge to edge at rest.
  PageController _pagesFor(double width) {
    final had = _pages;
    if (had != null && width == _width) return had;
    had?.dispose();
    _width = width;
    return _pages = PageController(
      initialPage: widget.index,
      viewportFraction: (width + PhotoOpenAmounts.pageGap) / width,
    );
  }

  void _onZoomed(bool zoomed) {
    setState(() => _zoomed = zoomed);
    widget.onZoomed(zoomed);
  }

  @override
  Widget build(BuildContext context) {
    return LayoutBuilder(
      builder: (context, area) => PageView.builder(
        controller: _pagesFor(area.maxWidth),
        physics: _zoomed ? const NeverScrollableScrollPhysics() : null,
        onPageChanged: (index) {
          if (!_placing) widget.onIndex(index);
        },
        itemCount: widget.photos.length,
        itemBuilder: (context, i) {
          final photo = widget.photos[i];
          return Padding(
            key: ValueKey(photo.id),
            padding: const EdgeInsets.symmetric(
              horizontal: PhotoOpenAmounts.pageGap / 2,
            ),
            child: PhotoZoomPage(
              photo: photo,
              room: widget.room,
              current: i == widget.index,
              label: widget.labelOf(photo),
              onTap: widget.onTap,
              onZoomed: _onZoomed,
            ),
          );
        },
      ),
    );
  }
}
