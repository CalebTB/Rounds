import 'package:flutter/rendering.dart';
import 'package:material_ui/material_ui.dart';

/// How much room the heading and the switch of an event's two pages take,
/// as last laid out, and how much of it stays over a page once the
/// heading has folded away. Each page starts its scroll with an
/// [EventPagesTopSpace] that tall, so the rest begins under the switch.
class EventPagesTopRoom extends ChangeNotifier {
  double _height = 0;
  double _stays = 0;

  double get height => _height;

  /// Told by the pages' layout, which lays the heading and the switch out
  /// first: the spaces listening are laid out again in the same frame.
  set height(double value) {
    if (value == _height) return;
    _height = value;
    notifyListeners();
  }

  /// How much of [height] stays over the page however far it scrolls: the
  /// switch under the bar, or nothing where it goes with the heading.
  double get stays => _stays;

  set stays(double value) {
    if (value == _stays) return;
    _stays = value;
    notifyListeners();
  }
}

/// What a page of an event's two pages starts its scroll with: [stays], a
/// sliver that goes first, then [room], a box at the top of what scrolls.
@immutable
class EventPagesTop {
  const EventPagesTop({
    required this.stays,
    required this.room,
    this.hasSwitch = true,
    required EventPagesTopRoom heights,
  }) : _heights = heights;

  /// Tells the scroll how much stays over its top (`EventPagesStays`).
  final Widget stays;

  /// The heading, and the room the switch takes under it
  /// (`EventPagesTopSpace`).
  final Widget room;

  /// Whether the switch is under the heading: not on an event with a cover
  /// and Details alone.
  final bool hasSwitch;

  final EventPagesTopRoom _heights;

  /// [child] in the middle of what is left of a page [page] tall under
  /// [room], for a page with a message and nothing else. Taller than
  /// that, it takes the height it needs and the page scrolls.
  Widget middle({required double page, required Widget child}) =>
      _EventPagesRest(room: _heights, page: page, child: child);
}

class _EventPagesRest extends SingleChildRenderObjectWidget {
  const _EventPagesRest({
    required this.room,
    required this.page,
    required super.child,
  });

  final EventPagesTopRoom room;
  final double page;

  @override
  RenderObject createRenderObject(BuildContext context) =>
      _RenderRest(room, page);

  @override
  void updateRenderObject(BuildContext context, RenderObject renderObject) {
    (renderObject as _RenderRest)
      ..room = room
      ..page = page;
  }
}

class _RenderRest extends RenderShiftedBox {
  _RenderRest(this._room, this._page) : super(null);

  EventPagesTopRoom _room;
  set room(EventPagesTopRoom value) {
    if (value == _room) return;
    if (attached) _room.removeListener(markNeedsLayout);
    _room = value;
    if (attached) _room.addListener(markNeedsLayout);
    markNeedsLayout();
  }

  double _page;
  set page(double value) {
    if (value == _page) return;
    _page = value;
    markNeedsLayout();
  }

  @override
  void attach(PipelineOwner owner) {
    super.attach(owner);
    _room.addListener(markNeedsLayout);
  }

  @override
  void detach() {
    _room.removeListener(markNeedsLayout);
    super.detach();
  }

  @override
  void performLayout() {
    final child = this.child!;
    final width = constraints.constrainWidth();
    child.layout(BoxConstraints.tightFor(width: width), parentUsesSize: true);
    final least = _page - _room.height;
    final height = least > child.size.height ? least : child.size.height;
    size = constraints.constrain(Size(width, height));
    (child.parentData! as BoxParentData).offset = Offset(
      0,
      (size.height - child.size.height) / 2,
    );
  }
}

/// Room as tall as the heading and the switch above an event's two pages,
/// with the page's own copy of the heading, [child], at its top.
class EventPagesTopSpace extends SingleChildRenderObjectWidget {
  const EventPagesTopSpace({super.key, required this.room, super.child});

  final EventPagesTopRoom room;

  @override
  RenderObject createRenderObject(BuildContext context) => _RenderSpace(room);

  @override
  void updateRenderObject(BuildContext context, RenderObject renderObject) {
    (renderObject as _RenderSpace).room = room;
  }
}

class _RenderSpace extends RenderProxyBox {
  _RenderSpace(this._room);

  EventPagesTopRoom _room;
  set room(EventPagesTopRoom value) {
    if (value == _room) return;
    if (attached) _room.removeListener(markNeedsLayout);
    _room = value;
    if (attached) _room.addListener(markNeedsLayout);
    markNeedsLayout();
  }

  @override
  void attach(PipelineOwner owner) {
    super.attach(owner);
    _room.addListener(markNeedsLayout);
  }

  @override
  void detach() {
    _room.removeListener(markNeedsLayout);
    super.detach();
  }

  @override
  Size computeDryLayout(covariant BoxConstraints constraints) =>
      constraints.constrain(Size(constraints.minWidth, _room.height));

  @override
  void performLayout() {
    size = computeDryLayout(constraints);
    child?.layout(BoxConstraints.tightFor(width: size.width));
  }

  // As tall as the room, whatever the heading in it would ask for.
  @override
  double computeMinIntrinsicHeight(double width) => _room.height;

  @override
  double computeMaxIntrinsicHeight(double width) => _room.height;

  @override
  double computeMinIntrinsicWidth(double height) => 0;

  @override
  double computeMaxIntrinsicWidth(double height) => 0;
}

/// The first sliver of a page's scroll. It takes no room and draws
/// nothing: it tells the scroll how much stays over its top
/// (`EventPagesTopRoom.stays`), so whatever is brought into view, by a
/// screen reader or a field taking the keyboard, lands under the switch
/// and not behind it.
class EventPagesStays extends LeafRenderObjectWidget {
  const EventPagesStays({super.key, required this.room});

  final EventPagesTopRoom room;

  @override
  RenderObject createRenderObject(BuildContext context) => _RenderStays(room);

  @override
  void updateRenderObject(BuildContext context, RenderObject renderObject) {
    (renderObject as _RenderStays).room = room;
  }
}

class _RenderStays extends RenderSliver {
  _RenderStays(this._room);

  EventPagesTopRoom _room;
  set room(EventPagesTopRoom value) {
    if (value == _room) return;
    if (attached) _room.removeListener(markNeedsLayout);
    _room = value;
    if (attached) _room.addListener(markNeedsLayout);
    markNeedsLayout();
  }

  @override
  void attach(PipelineOwner owner) {
    super.attach(owner);
    _room.addListener(markNeedsLayout);
  }

  @override
  void detach() {
    _room.removeListener(markNeedsLayout);
    super.detach();
  }

  @override
  void performLayout() {
    geometry = SliverGeometry(maxScrollObstructionExtent: _room.stays);
  }
}

/// Holds one of several things that take turns in the same place, each
/// keeping its size so nothing moves when they change: the three copies
/// of the heading of an event's two pages, one over the pages and one at
/// the top of each page's scroll, and the two faces of their top bar.
/// With [shown] false it is neither drawn, touched, read out nor on
/// stage.
class EventPagesSlot extends SingleChildRenderObjectWidget {
  const EventPagesSlot({super.key, required this.shown, super.child});

  final bool shown;

  @override
  SingleChildRenderObjectElement createElement() => _SlotElement(this);

  @override
  RenderObject createRenderObject(BuildContext context) => _RenderSlot(shown);

  @override
  void updateRenderObject(BuildContext context, RenderObject renderObject) {
    (renderObject as _RenderSlot).shown = shown;
  }
}

class _SlotElement extends SingleChildRenderObjectElement {
  _SlotElement(EventPagesSlot super.widget);

  @override
  void debugVisitOnstageChildren(ElementVisitor visitor) {
    if ((widget as EventPagesSlot).shown) {
      super.debugVisitOnstageChildren(visitor);
    }
  }
}

class _RenderSlot extends RenderProxyBox {
  _RenderSlot(this._shown);

  bool _shown;
  set shown(bool value) {
    if (value == _shown) return;
    _shown = value;
    markNeedsPaint();
    markNeedsSemanticsUpdate();
  }

  @override
  void paint(PaintingContext context, Offset offset) {
    if (_shown) super.paint(context, offset);
  }

  @override
  bool hitTest(BoxHitTestResult result, {required Offset position}) =>
      _shown && super.hitTest(result, position: position);

  @override
  void visitChildrenForSemantics(RenderObjectVisitor visitor) {
    if (_shown) super.visitChildrenForSemantics(visitor);
  }
}

/// Lays an event's two pages out under their shared top: the last child
/// is the top, as tall as it needs at the top edge, and the others each
/// fill the whole of the room, behind it. The top is laid out first and
/// its height told to [room], so the pages' own spaces for it are right
/// in the same frame.
class EventPagesLayout extends MultiChildRenderObjectWidget {
  const EventPagesLayout({
    super.key,
    required this.room,
    required this.onPageHeight,
    required super.children,
  });

  final EventPagesTopRoom room;

  /// Told how tall the pages are, as they are laid out.
  final ValueChanged<double> onPageHeight;

  @override
  RenderObject createRenderObject(BuildContext context) =>
      _RenderPages(room, onPageHeight);

  @override
  void updateRenderObject(BuildContext context, RenderObject renderObject) {
    (renderObject as _RenderPages)
      ..room = room
      ..onPageHeight = onPageHeight;
  }
}

class _PagesParentData extends ContainerBoxParentData<RenderBox> {}

class _RenderPages extends RenderBox
    with
        ContainerRenderObjectMixin<RenderBox, _PagesParentData>,
        RenderBoxContainerDefaultsMixin<RenderBox, _PagesParentData> {
  _RenderPages(this._room, this.onPageHeight);

  ValueChanged<double> onPageHeight;

  EventPagesTopRoom _room;
  set room(EventPagesTopRoom value) {
    if (value == _room) return;
    _room = value;
    markNeedsLayout();
  }

  @override
  void setupParentData(RenderBox child) {
    if (child.parentData is! _PagesParentData) {
      child.parentData = _PagesParentData();
    }
  }

  @override
  bool get sizedByParent => true;

  @override
  Size computeDryLayout(covariant BoxConstraints constraints) =>
      constraints.biggest;

  @override
  void performLayout() {
    final top = lastChild;
    if (top == null) return;
    onPageHeight(size.height);
    top.layout(
      BoxConstraints.tightFor(width: size.width),
      parentUsesSize: true,
    );
    final height = top.size.height;
    if (height != _room.height) {
      // The spaces that hold this room are laid out again, this frame.
      invokeLayoutCallback<BoxConstraints>((_) => _room.height = height);
    }
    for (
      var page = firstChild;
      page != null && page != top;
      page = childAfter(page)
    ) {
      page.layout(BoxConstraints.tight(size));
    }
  }

  @override
  void paint(PaintingContext context, Offset offset) =>
      defaultPaint(context, offset);

  @override
  bool hitTestChildren(BoxHitTestResult result, {required Offset position}) =>
      defaultHitTestChildren(result, position: position);
}
