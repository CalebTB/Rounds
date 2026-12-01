import 'package:material_ui/material_ui.dart';

import '../../core/theme/theme.dart';
import '../../core/widgets/widgets.dart';

/// A heading on a poll's page (MvpPoll, MvpPollHost): [title] in
/// `headline` over [line] in `footnote` and `text-muted`, `space-5` under
/// what is above it, `space-2` over its list and `space-1` in from the
/// sides.
class PollHeading extends StatelessWidget {
  const PollHeading({super.key, required this.title, required this.line});

  final String title;
  final String line;

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    return Padding(
      padding: const EdgeInsets.fromLTRB(
        AppSpacing.space1,
        AppSpacing.space5,
        AppSpacing.space1,
        AppSpacing.space2,
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        mainAxisSize: MainAxisSize.min,
        children: [
          Semantics(
            header: true,
            child: Text(
              title,
              style: AppTextStyles.headline.copyWith(color: c.text),
            ),
          ),
          Text(
            line,
            style: AppTextStyles.footnote.copyWith(color: c.textMuted),
          ),
        ],
      ),
    );
  }
}

/// The line under a friend's vote rows (MvpPoll), `space-2` under them and
/// `space-4` in, in `footnote` and `text-muted`; a screen reader hears it
/// as it changes (the board's `aria-live="polite"`).
class PollStatusLine extends StatelessWidget {
  const PollStatusLine(this.words, {super.key});

  final String words;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.fromLTRB(
        AppSpacing.space4,
        AppSpacing.space2,
        AppSpacing.space4,
        0,
      ),
      child: Semantics(
        liveRegion: true,
        child: Text(
          words,
          style: AppTextStyles.footnote.copyWith(
            color: context.colors.textMuted,
          ),
        ),
      ),
    );
  }
}

/// "See everyone's answers ›" (MvpPoll, MvpPollHost): `callout-strong`
/// with a chevron, centred, at least `tap-min` tall, `space-2` under what
/// is above it. Its icon is drawn at `icon-sm`, the token nearest the
/// board's 16.
class PollAnswersLink extends StatelessWidget {
  const PollAnswersLink({super.key, required this.label, required this.onTap});

  final String label;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    return Padding(
      padding: const EdgeInsets.only(top: AppSpacing.space2),
      child: Pressable(
        onTap: onTap,
        semanticLabel: label,
        child: ConstrainedBox(
          constraints: const BoxConstraints(minHeight: AppSizes.tapMin),
          child: Row(
            mainAxisAlignment: MainAxisAlignment.center,
            spacing: AppSpacing.space1,
            children: [
              Flexible(
                child: Text(
                  label,
                  textAlign: TextAlign.center,
                  style: AppTextStyles.calloutStrong.copyWith(color: c.text),
                ),
              ),
              AppIcon(
                AppIcons.chevronForward,
                size: AppSizes.iconSm,
                color: c.text,
              ),
            ],
          ),
        ),
      ),
    );
  }
}
