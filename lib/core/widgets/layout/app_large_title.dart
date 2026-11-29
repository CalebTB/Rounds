import 'package:material_ui/material_ui.dart';

import '../../theme/theme.dart';

/// The `large-title` under Home's top bar (TopBar README, Home form). It
/// scrolls with the content. Other tab roots carry theirs in the bar.
class AppLargeTitle extends StatelessWidget {
  const AppLargeTitle(this.text, {super.key});

  final String text;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.fromLTRB(
        AppSpacing.space1,
        AppSpacing.space1,
        AppSpacing.space1,
        AppSpacing.space2,
      ),
      child: Align(
        alignment: AlignmentDirectional.centerStart,
        child: Semantics(
          header: true,
          // A tab's name, one word on one line: at the largest text on a
          // small phone it shrinks to fit rather than break the word.
          child: FittedBox(
            fit: BoxFit.scaleDown,
            alignment: AlignmentDirectional.centerStart,
            child: Text(
              text,
              maxLines: 1,
              softWrap: false,
              style: AppTextStyles.largeTitle.copyWith(
                color: context.colors.text,
              ),
            ),
          ),
        ),
      ),
    );
  }
}
