import 'package:material_ui/material_ui.dart';

import '../../core/theme/theme.dart';

/// The body of every invite link board (MvpInvite, MvpInviteExpired,
/// MvpInviteMember): `space-6` side margins, [middle] centred in the room
/// above [bottom], and [bottom], when there is one, just above the home
/// indicator and never less than `space-4` from the screen's edge.
///
/// Once the words are taller than the screen, as at the largest text on a
/// small phone, the whole of it scrolls, the button after the words.
class InviteLinkFrame extends StatelessWidget {
  const InviteLinkFrame({super.key, required this.middle, this.bottom});

  final Widget middle;
  final Widget? bottom;

  @override
  Widget build(BuildContext context) {
    final end = bottom;
    return SafeArea(
      top: false,
      minimum: const EdgeInsets.only(bottom: AppSpacing.space4),
      child: LayoutBuilder(
        builder: (context, room) => SingleChildScrollView(
          child: Center(
            heightFactor: 1,
            child: ConstrainedBox(
              constraints: BoxConstraints(
                maxWidth: AppSizes.contentMax,
                minHeight: room.maxHeight,
              ),
              child: Padding(
                padding: const EdgeInsets.symmetric(
                  horizontal: AppSpacing.space6,
                ),
                // An empty first child, so the space either side of the
                // middle is the same: it sits centred above the bottom.
                child: Column(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    const SizedBox.shrink(),
                    Padding(
                      padding: const EdgeInsets.symmetric(
                        vertical: AppSpacing.space4,
                      ),
                      child: middle,
                    ),
                    end ?? const SizedBox.shrink(),
                  ],
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}
