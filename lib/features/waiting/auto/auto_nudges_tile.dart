import 'package:material_ui/material_ui.dart';

import '../../../core/widgets/widgets.dart';

/// One row of a list in the Automatic nudges sheet (V2NudgeAuto), drawn by
/// the shared menu row (`AppMenuRow`; Menus piece 1): its [title] in
/// `body-strong` over [note] in `footnote` and `text-muted`, and [end]
/// after them: a switch, or the tick on the pace picked.
///
/// With [onTap] the whole row is the target, and [picked] says whether it
/// is the one of its group picked now. The words wrap rather than cut
/// short, so the largest text reads whole.
class AutoNudgesTile extends StatelessWidget {
  const AutoNudgesTile({
    super.key,
    required this.title,
    required this.note,
    this.end,
    this.onTap,
    this.picked,
  });

  final String title;
  final String note;
  final Widget? end;
  final VoidCallback? onTap;
  final bool? picked;

  @override
  Widget build(BuildContext context) {
    return AppMenuRow(
      title: title,
      detail: note,
      end: end,
      onTap: onTap,
      selected: picked,
    );
  }
}
