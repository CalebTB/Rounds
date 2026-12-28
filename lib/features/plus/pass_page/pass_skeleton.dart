import 'package:material_ui/material_ui.dart';

import '../../../core/theme/theme.dart';
import '../../../core/widgets/widgets.dart';
import 'pass_title.dart';

/// The pass page while its first load runs: its title, which is always the
/// same, then the pass's rows and what the group has as blocks, once the
/// wait passes the quiet start. Screen readers hear "Loading" once.
class PassSkeleton extends StatelessWidget {
  const PassSkeleton({super.key});

  static const _passRows = 2;
  static const _hasRows = 4;

  @override
  Widget build(BuildContext context) => const CustomScrollView(
    slivers: [
      SliverToBoxAdapter(
        child: ContentMargins(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              PassTitle(),
              SkeletonList(rows: _passRows),
              Padding(
                padding: EdgeInsets.only(top: AppSpacing.space5),
                child: ExcludeSemantics(child: SkeletonList(rows: _hasRows)),
              ),
            ],
          ),
        ),
      ),
    ],
  );
}
