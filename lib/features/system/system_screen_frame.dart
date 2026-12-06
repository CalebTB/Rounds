import 'package:material_ui/material_ui.dart';

import '../../core/theme/theme.dart';
import '../../core/widgets/widgets.dart';

/// The frame of the launch's whole-screen states, as "You've been signed
/// out" has it (MvpSysSignedOut): the mark and the wordmark in the bar, and
/// [child], an error state, centred in what is left, `space-2` further in
/// than the screen's margin and no wider than `content-max`.
///
/// It scrolls when the text is large.
class SystemScreenFrame extends StatelessWidget {
  const SystemScreenFrame({super.key, required this.child});

  final Widget child;

  @override
  Widget build(BuildContext context) {
    return AppScreen(
      topBar: const AppTopBar.brand(),
      body: SafeArea(
        top: false,
        child: CustomScrollView(
          slivers: [
            SliverFillRemaining(
              hasScrollBody: false,
              child: Center(
                child: Padding(
                  padding: const EdgeInsets.symmetric(
                    horizontal: AppSpacing.space2,
                  ),
                  child: ConstrainedBox(
                    constraints: const BoxConstraints(
                      maxWidth: AppSizes.contentMax,
                    ),
                    child: child,
                  ),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
