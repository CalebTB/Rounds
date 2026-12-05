import 'package:material_ui/material_ui.dart';

import '../../core/theme/theme.dart';
import '../../core/widgets/widgets.dart';
import 'invite_link_frame.dart';

/// The invite's quiet wait, as the app's own start waits (`SetupScreen`):
/// nothing for `LoadingTiming.quietFor`, then the circles loader on `bg`.
class InviteLinkWaiting extends StatelessWidget {
  const InviteLinkWaiting({super.key});

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    return InviteLinkFrame(
      middle: Center(
        child: QuietStart(
          child: CirclesLoader(
            colors: MarkColors.on(c, c.bg),
            size: LoaderSize.launch,
          ),
        ),
      ),
    );
  }
}
