import 'package:flutter/rendering.dart';
import 'package:material_ui/material_ui.dart';

/// [child] as it is while it fits the room it is given, and in a scroll
/// view only once it is taller: a toast's message at the largest text.
///
/// Whether it fits is read from [child]'s own layout at the width it is
/// given, so everything the words are drawn with counts: the text size,
/// Bold Text, the inherited style.
///
/// The scroll view comes in after the frame that finds the words taller.
/// For that frame they are shown from their top and cut at the room's
/// bottom, as the scroll view shows them at rest, so nothing on screen
/// changes as it comes in. While the words fit there is no scroll view, so
/// a drag on them reaches what is around them, such as the toast's swipe
/// down.
class ScrollsWhenTaller extends StatefulWidget {
  const ScrollsWhenTaller({super.key, required this.child});

  final Widget child;

  @override
  State<ScrollsWhenTaller> createState() => _ScrollsWhenTallerState();
}

class _ScrollsWhenTallerState extends State<ScrollsWhenTaller> {
  bool _scrolls = false;
  bool _checking = false;
  bool _taller = false;

  /// Runs during layout: keeps the answer, and changes what is built only
  /// after the frame.
  void _measured(bool taller) {
    _taller = taller;
    if (taller == _scrolls || _checking) return;
    _checking = true;
    WidgetsBinding.instance.addPostFrameCallback((_) {
      _checking = false;
      if (mounted && _taller != _scrolls) {
        setState(() => _scrolls = _taller);
      }
    });
  }

  @override
  Widget build(BuildContext context) {
    return _TallerThanRoom(
      scrolls: _scrolls,
      onMeasured: _measured,
      child: _scrolls
          ? SingleChildScrollView(child: widget.child)
          : widget.child,
    );
  }
}

/// Compares its child's height at the width it is given with the room,
/// and tells [onMeasured] after each layout.
class _TallerThanRoom extends SingleChildRenderObjectWidget {
  const _TallerThanRoom({
    required this.scrolls,
    required this.onMeasured,
    required super.child,
  });

  /// Whether the child is the scroll view, which takes the room it is
  /// given; otherwise it is laid out at its own height.
  final bool scrolls;
  final ValueChanged<bool> onMeasured;

  @override
  RenderObject createRenderObject(BuildContext context) =>
      _RenderTallerThanRoom(scrolls: scrolls, onMeasured: onMeasured);

  @override
  void updateRenderObject(BuildContext context, RenderObject renderObject) {
    (renderObject as _RenderTallerThanRoom)
      ..scrolls = scrolls
      ..onMeasured = onMeasured;
  }
}

class _RenderTallerThanRoom extends RenderProxyBox {
  _RenderTallerThanRoom({required bool scrolls, required this.onMeasured})
    : _scrolls = scrolls;

  ValueChanged<bool> onMeasured;
  bool _clips = false;
  final _clip = LayerHandle<ClipRectLayer>();

  bool _scrolls;
  set scrolls(bool value) {
    if (value == _scrolls) return;
    _scrolls = value;
    markNeedsLayout();
  }

  /// The room's width, and as much height as the words want.
  BoxConstraints _own(BoxConstraints given) => _scrolls
      ? given
      : given.copyWith(minHeight: 0, maxHeight: double.infinity);

  @override
  Size computeDryLayout(covariant BoxConstraints constraints) {
    final shown = child;
    if (shown == null) return constraints.smallest;
    return constraints.constrain(shown.getDryLayout(_own(constraints)));
  }

  @override
  void performLayout() {
    final shown = child;
    if (shown == null) {
      size = constraints.smallest;
      return;
    }
    // The words' own height at this width; a scroll view gives its
    // content's.
    final taller =
        constraints.hasBoundedHeight &&
        shown.getMaxIntrinsicHeight(constraints.maxWidth) >
            constraints.maxHeight;
    shown.layout(_own(constraints), parentUsesSize: true);
    size = constraints.constrain(shown.size);
    _clips = shown.size.height > size.height;
    onMeasured(taller);
  }

  @override
  void paint(PaintingContext context, Offset offset) {
    if (!_clips) {
      _clip.layer = null;
      return super.paint(context, offset);
    }
    _clip.layer = context.pushClipRect(
      needsCompositing,
      offset,
      Offset.zero & size,
      super.paint,
      oldLayer: _clip.layer,
    );
  }

  @override
  void dispose() {
    _clip.layer = null;
    super.dispose();
  }
}
