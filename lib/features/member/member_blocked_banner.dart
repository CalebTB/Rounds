import 'package:material_ui/material_ui.dart';

import '../../core/theme/theme.dart';
import '../../core/widgets/widgets.dart';
import '../../l10n/generated/app_localizations.dart';
import 'member_icons.dart';

/// The banner on the profile of someone you blocked (MvpMemberBlocked):
/// on `fill`, `radius-md` corners, `space-3` by `space-4` in, the block
/// icon in `text-muted`, then "You blocked Alex" in `callout-strong` over
/// "Their chat messages are hidden for you." in `footnote` and
/// `text-muted`, and a small Unblock on `surface` at the end.
///
/// Unblock goes under the words once a word wouldn't fit beside it
/// (`TextAndEnd`). While [unblocking], it can't be pressed again. A screen
/// reader hears the banner as a status.
class MemberBlockedBanner extends StatelessWidget {
  const MemberBlockedBanner({
    super.key,
    required this.name,
    required this.unblocking,
    required this.onUnblock,
  });

  final String name;
  final bool unblocking;
  final VoidCallback onUnblock;

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    final strings = AppLocalizations.of(context);
    return Semantics(
      liveRegion: true,
      container: true,
      child: DecoratedBox(
        decoration: BoxDecoration(
          color: c.fill,
          borderRadius: BorderRadius.circular(AppRadii.radiusMd),
        ),
        child: Padding(
          padding: const EdgeInsets.symmetric(
            horizontal: AppSpacing.space4,
            vertical: AppSpacing.space3,
          ),
          child: Row(
            spacing: AppSpacing.space3,
            children: [
              AppIcon(
                MemberIcons.block,
                size: AppSizes.iconSm,
                color: c.textMuted,
              ),
              Expanded(
                child: TextAndEnd(
                  text: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Text(
                        strings.memberBlockedTitle(name),
                        style: AppTextStyles.calloutStrong.copyWith(
                          color: c.text,
                        ),
                      ),
                      Text(
                        strings.memberBlockedMessage,
                        style: AppTextStyles.footnote.copyWith(
                          color: c.textMuted,
                        ),
                      ),
                    ],
                  ),
                  end: AppButton(
                    label: strings.memberUnblock,
                    size: AppButtonSize.small,
                    tone: AppButtonTone.surface,
                    onPressed: unblocking ? null : onUnblock,
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
