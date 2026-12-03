import 'package:material_ui/material_ui.dart';

import '../../theme/theme.dart';
import '../layout/content_margins.dart';
import '../motion/unfold.dart';
import 'offline_banner.dart';

/// A pushed screen's body with the one-line offline banner over it
/// (OfflineBanner README: money actions are "disabled with a line saying
/// it needs a connection"), as Settle up, Owed to you and a member's
/// profile have it: "You're offline · Pay when you're back" ([waiting]),
/// `space-2` under the top bar, unfolding in while [offline] and folding
/// away when the connection returns (`Unfold`), and pushing [child] down.
///
/// At the largest text on a small phone the banner scrolls in its own
/// room, at most `chatNoticesMaxShare` of the screen, as chat's does, so
/// [child] keeps some.
class OfflineStrip extends StatelessWidget {
  const OfflineStrip({
    super.key,
    required this.offline,
    required this.waiting,
    required this.child,
  });

  final bool offline;

  /// What waits for the connection, at the banner's end.
  final String waiting;

  /// The screen's body, under the banner, filling the rest.
  final Widget child;

  @override
  Widget build(BuildContext context) => LayoutBuilder(
    builder: (context, room) => Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        ConstrainedBox(
          constraints: BoxConstraints(
            maxHeight: room.maxHeight * ComponentAmounts.chatNoticesMaxShare,
          ),
          child: SingleChildScrollView(
            child: Unfold(
              open: offline,
              child: ContentMargins(
                child: Padding(
                  padding: const EdgeInsets.only(top: AppSpacing.space2),
                  child: OfflineBanner.offline(waiting: waiting, oneLine: true),
                ),
              ),
            ),
          ),
        ),
        Expanded(child: child),
      ],
    ),
  );
}
