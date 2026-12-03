import 'package:material_ui/material_ui.dart';

import '../../core/theme/theme.dart';
import '../../core/widgets/widgets.dart';

/// One pay link in a list group: its letter tile, its name over the
/// handle, and Open or Copy, small and secondary (MvpSettle); or, on your
/// own profile, the handle alone, or "Not added" with Add (MvpYou).
///
/// With no [action] the row ends with the words.
class PayLinkRow extends StatelessWidget {
  const PayLinkRow({
    super.key,
    required this.mark,
    required this.title,
    required this.handle,
    this.action,
    this.onTap,
  });

  final String mark;
  final String title;
  final String handle;

  /// The small button's word, or null for none.
  final String? action;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    // As a thing's `AppListRow`, but the name and the handle wrap rather
    // than end in "…", and a handle with no spaces, as an email is,
    // shrinks to fit its line rather than break (`WidestWordFits`).
    final words = Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      mainAxisSize: MainAxisSize.min,
      children: [
        WidestWordFits(
          child: Text(
            title,
            style: AppTextStyles.bodyStrong.copyWith(color: c.text),
          ),
        ),
        WidestWordFits(
          child: Text(
            handle,
            style: AppTextStyles.footnote.copyWith(color: c.textMuted),
          ),
        ),
      ],
    );
    final label = action;
    return RowHairline(
      hasLeading: true,
      child: ConstrainedBox(
        constraints: const BoxConstraints(minHeight: AppSizes.rowMin),
        child: Padding(
          padding: const EdgeInsets.symmetric(
            horizontal: AppSpacing.space4,
            vertical: AppSpacing.space2,
          ),
          child: Row(
            spacing: AppSpacing.space3,
            children: [
              _MarkTile(mark),
              Expanded(
                child: label == null
                    ? words
                    : TextAndEnd(
                        text: words,
                        end: AppButton(
                          label: label,
                          size: AppButtonSize.small,
                          tone: AppButtonTone.secondary,
                          onPressed: onTap,
                        ),
                      ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

/// A pay app's letter in `body-strong` on a `bg` tile with `radius-xs`, as
/// wide as a row avatar (MvpSettle's "V", "$" and "Z"). Screen readers
/// skip it; the row's name says which.
class _MarkTile extends StatelessWidget {
  const _MarkTile(this.mark);

  final String mark;

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    return ExcludeSemantics(
      child: SizedBox.fromSize(
        size: const Size.square(AppSizes.avatarSm),
        child: DecoratedBox(
          decoration: BoxDecoration(
            color: c.bg,
            borderRadius: BorderRadius.circular(AppRadii.radiusXs),
          ),
          child: Center(
            child: FittedBox(
              fit: BoxFit.scaleDown,
              child: Text(
                mark,
                style: AppTextStyles.bodyStrong.copyWith(color: c.text),
              ),
            ),
          ),
        ),
      ),
    );
  }
}
