import 'package:material_ui/material_ui.dart';

import '../../theme/theme.dart';

/// Android: the twelve months in the Material menu, opened over the field
/// that [fieldContext] belongs to, with the month already picked over the
/// field. Returns the month picked, or null.
Future<int?> showMonthMenu(
  BuildContext fieldContext, {
  required List<String> names,
  required int? month,
}) {
  final c = fieldContext.colors;
  final field = fieldContext.findRenderObject()! as RenderBox;
  final overlay =
      Navigator.of(fieldContext).overlay!.context.findRenderObject()!
          as RenderBox;
  final place = Rect.fromPoints(
    field.localToGlobal(Offset.zero, ancestor: overlay),
    field.localToGlobal(field.size.bottomRight(Offset.zero), ancestor: overlay),
  );
  return showMenu<int>(
    context: fieldContext,
    position: RelativeRect.fromRect(place, Offset.zero & overlay.size),
    initialValue: month,
    color: c.surface,
    items: [
      for (var i = 0; i < names.length; i++)
        PopupMenuItem<int>(
          value: i + 1,
          child: Text(
            names[i],
            style: AppTextStyles.body.copyWith(color: c.text),
          ),
        ),
    ],
  );
}
