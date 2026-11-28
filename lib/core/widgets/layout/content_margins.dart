import 'package:material_ui/material_ui.dart';

import '../../theme/theme.dart';

/// A screen's column of content: the `space-4` side margins, and at most
/// `content-max` wide in the middle of a wide screen (design system,
/// layout).
class ContentMargins extends StatelessWidget {
  const ContentMargins({super.key, required this.child});

  final Widget child;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: AppSpacing.space4),
      child: Center(
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: AppSizes.contentMax),
          child: child,
        ),
      ),
    );
  }
}
