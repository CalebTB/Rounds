import 'package:material_ui/material_ui.dart';

import '../../core/theme/theme.dart';
import '../../core/widgets/widgets.dart';

/// The middle of an invite that can't be joined from here (MvpInviteExpired,
/// MvpInviteMember): a [picture], a `title-2` heading, a `callout` line at
/// most about 30 characters wide, and medium buttons stacked under it, as
/// the error state lays them out, `space-2` further in than the screen.
class InviteLinkOutcome extends StatelessWidget {
  const InviteLinkOutcome({
    super.key,
    required this.picture,
    required this.title,
    required this.message,
    required this.actions,
  });

  final Widget picture;
  final String title;
  final String message;
  final List<Widget> actions;

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: AppSpacing.space2),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        spacing: AppSpacing.space2,
        children: [
          picture,
          Padding(
            padding: const EdgeInsets.only(top: AppSpacing.space2),
            child: Semantics(
              header: true,
              child: WidestWordFits(
                child: Text(
                  title,
                  textAlign: TextAlign.center,
                  style: AppTextStyles.title2.copyWith(color: c.text),
                ),
              ),
            ),
          ),
          MaxCharacters(
            characters: ComponentAmounts.messageMaxCharacters,
            style: AppTextStyles.callout,
            child: Text(
              message,
              textAlign: TextAlign.center,
              style: AppTextStyles.callout.copyWith(color: c.textMuted),
            ),
          ),
          if (actions.isNotEmpty)
            Padding(
              padding: const EdgeInsets.only(top: AppSpacing.space3),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                spacing: AppSpacing.space1,
                children: actions,
              ),
            ),
        ],
      ),
    );
  }
}
