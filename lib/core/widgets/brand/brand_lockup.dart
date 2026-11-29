import 'package:material_ui/material_ui.dart';

import '../../config/app_config.dart';
import '../../theme/theme.dart';
import 'circles_mark.dart';
import 'mark_colors.dart';

/// The mark and the wordmark side by side, as in the Home top bar.
///
/// The wordmark is the brand, not reading text, so it keeps its size when
/// the phone's text size goes up (as the outlined lockup file does). Screen
/// readers hear the product name once.
class BrandLockup extends StatelessWidget {
  const BrandLockup({super.key, required this.ground});

  /// The colour behind the lockup, for the mark's lens.
  final Color ground;

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    return Semantics(
      label: AppConfig.appName,
      excludeSemantics: true,
      child: Row(
        mainAxisSize: MainAxisSize.min,
        spacing: ComponentAmounts.brandGap,
        children: [
          CirclesMark(colors: MarkColors.on(c, ground), size: AppSizes.iconMd),
          Flexible(
            child: FittedBox(
              fit: BoxFit.scaleDown,
              alignment: AlignmentDirectional.centerStart,
              child: Text(
                AppConfig.wordmark,
                maxLines: 1,
                textScaler: TextScaler.noScaling,
                style: AppTextStyles.wordmarkSm.copyWith(color: c.text),
              ),
            ),
          ),
        ],
      ),
    );
  }
}
