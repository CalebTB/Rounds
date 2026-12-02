import 'package:material_ui/material_ui.dart';

import '../../core/theme/theme.dart';
import '../../core/widgets/widgets.dart';

/// The thread on its first load (Loading README, Skeleton): bubbles on
/// their way, a friend's on the left with a face and yours on the right,
/// sitting at the bottom as the thread does. Each bubble is as tall as a
/// one-line message at the phone's text size, so nothing jumps when they
/// land. It shows nothing for its first 300 ms (`QuietStart`), and its
/// blocks pulse together (`SkeletonBlock`).
class ChatSkeleton extends StatelessWidget {
  const ChatSkeleton({super.key});

  /// Friend, friend, yours, friend, yours: each bubble's share of the
  /// widest a bubble can be.
  static final _bubbles = <({bool own, double share})>[
    (own: false, share: ComponentAmounts.skeletonTitleWidths[0]),
    (own: false, share: ComponentAmounts.skeletonDetailWidths[1]),
    (own: true, share: ComponentAmounts.skeletonTitleWidths[1]),
    (own: false, share: ComponentAmounts.skeletonDetailWidths[0]),
    (own: true, share: ComponentAmounts.skeletonTitleWidths[0]),
  ];

  @override
  Widget build(BuildContext context) {
    final painter = TextPainter(
      text: TextSpan(
        style: DefaultTextStyle.of(context).style.merge(AppTextStyles.body),
      ),
      textDirection: Directionality.of(context),
      textScaler: MediaQuery.textScalerOf(context),
    );
    // A bubble: one line of `body` with `space-2` above and below.
    final tall = painter.preferredLineHeight + AppSpacing.space2 * 2;
    painter.dispose();
    return ExcludeSemantics(
      child: QuietStart(
        child: SingleChildScrollView(
          reverse: true,
          physics: const NeverScrollableScrollPhysics(),
          padding: const EdgeInsets.symmetric(vertical: AppSpacing.space2),
          child: ContentMargins(
            child: LayoutBuilder(
              builder: (context, constraints) {
                final widest =
                    constraints.maxWidth * ComponentAmounts.chatBubbleMaxShare;
                return Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  spacing: AppSpacing.space3,
                  children: [
                    for (final bubble in _bubbles)
                      Row(
                        mainAxisAlignment: bubble.own
                            ? MainAxisAlignment.end
                            : MainAxisAlignment.start,
                        crossAxisAlignment: CrossAxisAlignment.end,
                        spacing: AppSpacing.space2,
                        children: [
                          if (!bubble.own)
                            const SkeletonBlock.circle(size: AppSizes.avatarSm),
                          SkeletonBlock(
                            height: tall,
                            width: widest * bubble.share,
                            radius: AppRadii.radiusLg,
                          ),
                        ],
                      ),
                  ],
                );
              },
            ),
          ),
        ),
      ),
    );
  }
}
