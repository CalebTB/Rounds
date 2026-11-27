import 'package:material_ui/material_ui.dart';

import '../../theme/theme.dart';

/// A screen: its top bar, then its body filling the rest, on `bg`.
///
/// The top bar stays put and the body scrolls under it (TopBar README).
class AppScreen extends StatelessWidget {
  const AppScreen({super.key, required this.topBar, required this.body});

  final Widget topBar;
  final Widget body;

  @override
  Widget build(BuildContext context) {
    return ColoredBox(
      color: context.colors.bg,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          topBar,
          Expanded(child: body),
        ],
      ),
    );
  }
}

/// A body with one thing in the middle, such as an empty state, and an
/// optional [header] above it, such as Home's large title. It scrolls
/// instead of clipping when the text is large, keeps the `space-4` side
/// margin, and stops at `content-max` on wide screens.
class AppCenteredBody extends StatelessWidget {
  const AppCenteredBody({
    super.key,
    required this.child,
    this.header,
    this.controller,
  });

  final Widget child;
  final Widget? header;
  final ScrollController? controller;

  @override
  Widget build(BuildContext context) {
    final top = header;
    return CustomScrollView(
      controller: controller,
      slivers: [
        if (top != null) SliverToBoxAdapter(child: _Margins(child: top)),
        SliverFillRemaining(
          hasScrollBody: false,
          child: Center(child: _Margins(child: child)),
        ),
      ],
    );
  }
}

class _Margins extends StatelessWidget {
  const _Margins({required this.child});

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
