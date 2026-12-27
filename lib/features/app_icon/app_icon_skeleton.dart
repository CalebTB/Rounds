import 'package:material_ui/material_ui.dart';

import '../../core/theme/theme.dart';
import '../../core/widgets/widgets.dart';
import 'app_icon_choice.dart';
import 'app_icon_heading.dart';

/// The picker while it asks whether the person has Rounds+ (Loading
/// README, Skeleton): the title and its line, which are the app's own
/// words, then a skeleton row for each icon. The rows show nothing for
/// their first 300 ms, and screen readers hear "Loading" once.
class AppIconSkeleton extends StatelessWidget {
  const AppIconSkeleton({super.key});

  @override
  Widget build(BuildContext context) {
    return ListView(
      padding: const EdgeInsets.only(bottom: AppSpacing.space6),
      children: [
        ContentMargins(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              const AppIconHeading(),
              SkeletonList(rows: AppIconChoice.values.length, details: false),
            ],
          ),
        ),
      ],
    );
  }
}
