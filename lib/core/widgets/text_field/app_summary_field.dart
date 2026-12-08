import 'package:material_ui/material_ui.dart';

import '../../theme/theme.dart';
import '../list_row/row_parts.dart';
import 'field_box.dart';

/// A field that sums up what a sheet holds and opens it, as MvpCreate's
/// Where does: the text field's look, its label inside, and under the
/// floated label the [title] in `body-strong` and the [detail] under it in
/// `footnote` and `text-muted`, on one line that ends in "…" when it runs
/// long, as the board draws the address. The chevron at the end says a
/// tap opens the sheet, where the whole of each can be read and changed.
///
/// With only a [detail], it is the main line, in full, as the event page
/// shows an address with no place name. With neither, the label rests in
/// the middle, as an empty field's does (MvpCreateEmpty). A screen reader
/// hears a button with the label and what is set.
///
/// [leading], such as Who's it for's group or circle mark (V2CircleCreate),
/// sits at the start, `space-3` before the words, as the field box puts it.
class AppSummaryField extends StatelessWidget {
  const AppSummaryField({
    super.key,
    required this.label,
    required this.title,
    required this.detail,
    required this.onTap,
    this.leading,
  });

  /// A noun ("Where").
  final String label;

  /// The main line, such as the place's name, or null for none.
  final String? title;

  /// The line under it, such as the address, or null for none.
  final String? detail;
  final VoidCallback onTap;

  /// Decoration at the start: the words say what it is.
  final Widget? leading;

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    final main = title ?? detail;
    final more = title == null ? null : detail;
    return Semantics(
      button: true,
      label: label,
      value: [?main, ?more].join('\n'),
      excludeSemantics: true,
      onTap: onTap,
      child: GestureDetector(
        behavior: HitTestBehavior.opaque,
        onTap: onTap,
        child: FieldBox(
          label: label,
          value: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            mainAxisSize: MainAxisSize.min,
            children: [
              if (main != null)
                Text(
                  main,
                  style: AppTextStyles.bodyStrong.copyWith(color: c.text),
                ),
              if (more != null)
                Text(
                  more,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: AppTextStyles.footnote.copyWith(color: c.textMuted),
                ),
            ],
          ),
          floated: main != null || more != null,
          focused: false,
          hasError: false,
          enabled: true,
          trailing: const AppRowChevron(),
          leading: leading,
        ),
      ),
    );
  }
}
