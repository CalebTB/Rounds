import 'package:material_ui/material_ui.dart';

import '../../core/theme/theme.dart';
import '../../core/widgets/widgets.dart';

/// Home's scrolling body: the large [title], which scrolls with the
/// content, then [child] under it. Both keep the `space-4` side margins and
/// stop at `content-max` on wide screens (`ContentMargins`).
///
/// One scroll view for every state, unlike `AppCenteredBody`, so the tab's
/// scroll controller and the pull to refresh stay with it when the error
/// state gives way to Home.
///
/// With [centered], [child] sits in the middle of the space left under the
/// title, as the error state does (MvpHomeError); otherwise it starts right
/// under the title, with `space-6` to spare at the bottom.
///
/// A [banner], the offline banner (MvpHomeOffline), sits above the title.
class HomeScrollBody extends StatelessWidget {
  const HomeScrollBody({
    super.key,
    required this.title,
    required this.child,
    this.centered = false,
    this.controller,
    this.banner,
  });

  final Widget title;
  final Widget child;
  final bool centered;
  final ScrollController? controller;
  final Widget? banner;

  @override
  Widget build(BuildContext context) {
    return CustomScrollView(
      controller: controller,
      slivers: [
        if (banner case final banner?)
          SliverToBoxAdapter(child: ContentMargins(child: banner)),
        SliverToBoxAdapter(child: ContentMargins(child: title)),
        if (centered)
          SliverFillRemaining(
            hasScrollBody: false,
            child: Center(child: ContentMargins(child: child)),
          )
        else
          SliverPadding(
            padding: const EdgeInsets.only(bottom: AppSpacing.space6),
            sliver: SliverToBoxAdapter(child: ContentMargins(child: child)),
          ),
      ],
    );
  }
}
