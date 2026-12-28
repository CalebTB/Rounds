import 'package:material_ui/material_ui.dart';

import '../../../core/theme/theme.dart';
import '../event/event_pages_controller.dart';

/// An event's screen: its top [bar] over its [body], as `AppScreen` lays
/// out any screen, until it has a cover, which runs up under the bar and
/// the phone's status bar (V2EventCoverUpcoming). Then the body has the
/// whole screen and the bar lies over its top. Between the two the body
/// grows and shrinks with the cover (`EventPagesController.coverOpen`), and
/// both keep their place in the tree, so nothing on the event is lost as a
/// cover comes or goes.
class EventCoverFrame extends StatelessWidget {
  const EventCoverFrame({
    super.key,
    required this.controller,
    required this.bar,
    required this.body,
  });

  /// Null for an event with one page and no cover.
  final EventPagesController? controller;
  final Widget bar;
  final Widget body;

  @override
  Widget build(BuildContext context) => ColoredBox(
    color: context.colors.bg,
    child: CustomMultiChildLayout(
      delegate: _Frame(controller),
      children: [
        LayoutId(id: _Part.body, child: body),
        LayoutId(id: _Part.bar, child: bar),
      ],
    ),
  );
}

enum _Part { bar, body }

class _Frame extends MultiChildLayoutDelegate {
  _Frame(this.controller) : super(relayout: controller);

  final EventPagesController? controller;

  @override
  void performLayout(Size size) {
    final bar = layoutChild(
      _Part.bar,
      // As tall as it asks to be, as in `AppScreen`'s column.
      BoxConstraints.tightFor(width: size.width),
    );
    controller?.barIs(bar.height);
    final over = bar.height * (1 - (controller?.coverOpen ?? 0));
    layoutChild(
      _Part.body,
      BoxConstraints.tight(Size(size.width, size.height - over)),
    );
    positionChild(_Part.bar, Offset.zero);
    positionChild(_Part.body, Offset(0, over));
  }

  @override
  bool shouldRelayout(_Frame old) => controller != old.controller;
}
