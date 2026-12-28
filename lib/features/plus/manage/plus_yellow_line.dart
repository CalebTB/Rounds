import 'package:material_ui/material_ui.dart';

import '../../../core/theme/theme.dart';
import '../../../core/widgets/widgets.dart';

/// Something about Rounds+ that needs a person, with the one thing to do
/// about it: that it ended, in Group settings (V2PlusManageLapsed), and
/// that Apple couldn't take a payment, on the pass page (V2PlusPassGrace).
///
/// On `sunny-tint` with `radius-md`: [title] in `callout-strong` over
/// [detail] in `footnote`, both `sunny-ink`, and a small `surface` button
/// at the end, under the words once it would crowd them (`TextAndEnd`).
/// With no [onAction] it only says so.
class PlusYellowLine extends StatelessWidget {
  const PlusYellowLine({
    super.key,
    required this.title,
    required this.detail,
    required this.action,
    required this.onAction,
  });

  final String title;
  final String detail;

  /// What the button says.
  final String action;
  final VoidCallback? onAction;

  @override
  Widget build(BuildContext context) {
    final ink = context.colors.sunnyInk;
    final tap = onAction;
    final words = Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      mainAxisSize: MainAxisSize.min,
      children: [
        Text(title, style: AppTextStyles.calloutStrong.copyWith(color: ink)),
        Text(detail, style: AppTextStyles.footnote.copyWith(color: ink)),
      ],
    );
    return DecoratedBox(
      decoration: BoxDecoration(
        color: context.colors.sunnyTint,
        borderRadius: BorderRadius.circular(AppRadii.radiusMd),
      ),
      child: Padding(
        padding: const EdgeInsetsDirectional.fromSTEB(
          AppSpacing.space4,
          AppSpacing.space3,
          AppSpacing.space3,
          AppSpacing.space3,
        ),
        child: tap == null
            ? words
            : TextAndEnd(
                text: words,
                underGap: AppSpacing.space2,
                end: AppButton(
                  label: action,
                  size: AppButtonSize.small,
                  tone: AppButtonTone.surface,
                  onPressed: tap,
                ),
              ),
      ),
    );
  }
}
