import 'package:flutter/widgets.dart';

/// Tells a row inside a list group whether it is the first one, so only
/// the rows under it draw the hairline above themselves.
class ListGroupPosition extends InheritedWidget {
  const ListGroupPosition({
    super.key,
    required this.isFirst,
    required super.child,
  });

  final bool isFirst;

  /// True for the first row of a group, and for a row outside any group.
  static bool isFirstOf(BuildContext context) =>
      context
          .dependOnInheritedWidgetOfExactType<ListGroupPosition>()
          ?.isFirst ??
      true;

  @override
  bool updateShouldNotify(ListGroupPosition oldWidget) =>
      oldWidget.isFirst != isFirst;
}
