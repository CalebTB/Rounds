import 'package:flutter/services.dart';
import 'package:material_ui/material_ui.dart';

import '../../../core/theme/theme.dart';
import '../../../core/widgets/text_field/max_code_points.dart';

/// The Add field in a tile's place (MvpBringEmpty): the tile's box on
/// `surface` with a 2px `plum` ring inside it, the field in `bodyStrong`
/// with its hint in `text-subtle`, and under it the note in `footnote` and
/// `text-muted`. The field wraps, as a tile's name does, and its return
/// key is Done: [onSubmitted] hears it, and the field keeps the keyboard,
/// so the next thing can be typed straight after.
///
/// [maxLength] caps it in characters as the server counts them, when the
/// limits are known.
class BringFieldTile extends StatelessWidget {
  const BringFieldTile({
    super.key,
    required this.controller,
    required this.focusNode,
    required this.hint,
    required this.note,
    required this.onSubmitted,
    this.maxLength,
  });

  final TextEditingController controller;
  final FocusNode focusNode;
  final String hint;
  final String note;
  final ValueChanged<String> onSubmitted;
  final int? maxLength;

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    final max = maxLength;
    return GestureDetector(
      behavior: HitTestBehavior.opaque,
      onTap: focusNode.requestFocus,
      child: DecoratedBox(
        decoration: BoxDecoration(
          color: c.surface,
          borderRadius: BorderRadius.circular(AppRadii.radiusMd),
          border: Border.all(color: c.plum, width: Hairlines.ring),
        ),
        child: ConstrainedBox(
          constraints: const BoxConstraints(minHeight: AppSizes.dateTileLg),
          child: Padding(
            padding: const EdgeInsets.all(AppSpacing.space3),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              spacing: AppSpacing.space2,
              children: [
                Material(
                  type: MaterialType.transparency,
                  child: TextField(
                    controller: controller,
                    focusNode: focusNode,
                    maxLines: null,
                    keyboardType: TextInputType.text,
                    textInputAction: TextInputAction.done,
                    textCapitalization: TextCapitalization.sentences,
                    inputFormatters: [
                      FilteringTextInputFormatter.singleLineFormatter,
                      if (max != null) MaxCodePointsFormatter(max),
                    ],
                    // Return saves and keeps the keyboard up.
                    onEditingComplete: () {},
                    onSubmitted: onSubmitted,
                    cursorColor: c.plum,
                    style: AppTextStyles.bodyStrong.copyWith(color: c.text),
                    decoration: InputDecoration.collapsed(
                      hintText: hint,
                      hintStyle: AppTextStyles.bodyStrong.copyWith(
                        color: c.textSubtle,
                      ),
                    ),
                  ),
                ),
                Text(
                  note,
                  style: AppTextStyles.footnote.copyWith(color: c.textMuted),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
